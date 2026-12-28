-- Perception.lua
-- Convierte un "snapshot" del entorno en conclusiones útiles:
-- enemigo más cercano, distancia, amenazas entrantes con su tiempo de llegada,
-- oportunidades de contraataque, si está acorralado y si está en desventaja.
--
-- Este módulo es PURO: no toca Roblox. El adaptador de servidor (Sensors.lua)
-- es quien construye el snapshot a partir de lo que el juego expone
-- (posiciones, HP, atributos del personaje). Así la lógica se prueba fuera de Studio.
--
-- Snapshot esperado:
-- {
--   time = number,
--   self = { pos = Vector3|{x,y,z}, hp, maxHp, stamina, maxStamina, ult (0..1), state, facing = Vector3 },
--   enemies = { { id, pos, hp, maxHp, state, attack = { kind, startedAt, eta, hitDuration } or nil,
--                 recoveringUntil = number or nil, lastAttackAt = number or nil } },
--   walls = { nearbyCount = number, blockedBehind = bool },  -- obstáculos
-- }

local Perception = {}

local function xyz(v)
	-- Acepta Vector3 de Roblox o tabla {x,y,z} (para pruebas).
	return v.X or v.x, v.Y or v.y, v.Z or v.z
end

local function distance(a, b)
	local ax, ay, az = xyz(a)
	local bx, by, bz = xyz(b)
	local dx, dy, dz = ax - bx, ay - by, az - bz
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end
Perception.Distance = distance

-- Ángulo (grados) entre la dirección en la que mira self y el enemigo.
local function angleTo(selfPos, facing, targetPos)
	local sx, sy, sz = xyz(selfPos)
	local tx, ty, tz = xyz(targetPos)
	local fx, fy, fz = xyz(facing or { x = 0, y = 0, z = -1 })
	local dx, dz = tx - sx, tz - sz
	local len = math.sqrt(dx * dx + dz * dz)
	local flen = math.sqrt(fx * fx + fz * fz)
	if len < 1e-4 or flen < 1e-4 then return 0 end
	local cos = (dx * fx + dz * fz) / (len * flen)
	cos = math.max(-1, math.min(1, cos))
	return math.deg(math.acos(cos))
end
Perception.AngleTo = angleTo

local function classifyRange(d)
	if d <= 4.5 then return "close" end
	if d <= 9 then return "mid" end
	return "far"
end
Perception.ClassifyRange = classifyRange

-- Analiza el snapshot completo.
function Perception.Analyze(snap)
	local me = snap.self
	local result = {
		target = nil,
		distance = math.huge,
		range = "far",
		threats = {},          -- ataques entrantes ordenados por urgencia
		mostUrgent = nil,      -- la amenaza más inminente
		punishTarget = nil,    -- enemigo en recuperación al alcance
		inDanger = false,      -- hay un ataque entrante que vale la pena responder
		hpRatio = me.hp / math.max(me.maxHp, 1),
		staminaRatio = me.stamina / math.max(me.maxStamina, 1),
		trapped = (snap.walls and snap.walls.blockedBehind) or false,
		crowded = ((snap.walls and snap.walls.nearbyCount) or 0) >= 6,
		advantage = 0,         -- -1 (en desventaja) .. +1 (ventaja)
		disadvantage = false,
	}

	local now = snap.time or 0
	local bestScore = -math.huge

	for _, e in ipairs(snap.enemies or {}) do
		local d = distance(me.pos, e.pos)
		if d < result.distance then
			result.distance = d
			result.target = e
		end

		-- Amenazas: un enemigo atacando cuyo golpe aún no ha llegado.
		if e.attack then
			local startedAt = e.attack.startedAt or now
			local eta = (startedAt + (e.attack.eta or 0.3)) - now
			if eta > -0.05 and d <= 12 then
				local threat = {
					enemy = e,
					kind = e.attack.kind or "light",
					eta = math.max(eta, 0),
					distance = d,
					-- Un golpe pesado vale más porque cuesta más recibirlo.
					severity = (e.attack.kind == "heavy" and 1.6) or (e.attack.kind == "ult" and 2.5) or 1.0,
				}
				threat.urgency = threat.severity / math.max(threat.eta, 0.05)
				table.insert(result.threats, threat)
				if threat.urgency > bestScore then
					bestScore = threat.urgency
					result.mostUrgent = threat
				end
			end
		end

		-- Oportunidad de castigo: el enemigo está recuperándose tras un ataque.
		if e.recoveringUntil and now < e.recoveringUntil and d <= 8 then
			if not result.punishTarget or d < result.punishTarget.distance then
				result.punishTarget = { enemy = e, distance = d, windowLeft = e.recoveringUntil - now }
			end
		end
	end

	table.sort(result.threats, function(a, b) return a.urgency > b.urgency end)

	if result.target then
		result.range = classifyRange(result.distance)
		result.angle = angleTo(me.pos, me.facing, result.target.pos)
	end

	result.inDanger = result.mostUrgent ~= nil

	-- Ventaja: combinación de HP relativo y número de enemigos cercanos.
	local enemyHp, enemyMax = 0, 0
	for _, e in ipairs(snap.enemies or {}) do
		if distance(me.pos, e.pos) <= 15 then
			enemyHp = enemyHp + e.hp
			enemyMax = enemyMax + e.maxHp
		end
	end
	local enemyRatio = enemyMax > 0 and (enemyHp / enemyMax) or 1
	local nearCount = 0
	for _, e in ipairs(snap.enemies or {}) do
		if distance(me.pos, e.pos) <= 15 then nearCount = nearCount + 1 end
	end

	local raw = (result.hpRatio - enemyRatio) * 0.8 - math.max(nearCount - 1, 0) * 0.25
	if result.trapped then raw = raw - 0.25 end
	result.advantage = math.max(-1, math.min(1, raw))
	result.disadvantage = result.advantage < -0.25 or (result.hpRatio < 0.3 and nearCount > 0)

	return result
end

return Perception
