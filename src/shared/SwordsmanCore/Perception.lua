-- Perception.lua
-- Convierte lo observable del combate en conclusiones que la IA puede razonar:
-- distancias, ángulos, amenazas con tiempo de impacto, ventanas de castigo,
-- ventaja relativa y si el espadachín está acorralado.
--
-- Pura: sólo lee el estado de Combat:observe() y del propio luchador. No ve nada
-- que el juego no exponga. Un rival en fase "windup" es una amenaza que la IA
-- puede leer; los datos internos (ult, stamina) del rival sólo se ven si la
-- percepción lo permite (opts.seeRivalStamina).

local Config = require(script.Parent.Config)
local Weapons = require(script.Parent.Weapons)

local Perception = {}

local function wrap(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end

local function dist(a, b)
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end
Perception.Distance = dist

-- Ángulo relativo: 0 = el rival está justo delante de mí.
function Perception.RelativeAngle(me, other)
	return wrap(math.atan(other.z - me.z, other.x - me.x) - me.facing)
end

-- Clasificación de distancia relativa al arma propia.
function Perception.RangeBand(distance, weaponId)
	local w = Weapons.Get(weaponId)
	if distance <= w.reach * 0.55 then return "close" end
	if distance <= w.reach * 1.1 then return "mid" end
	if distance <= w.reach * 1.9 then return "far" end
	return "out"
end

-- Analiza el estado observado.
-- snap = { me = observe(self), rivals = { observe(...) }, time = t }
function Perception.Analyze(snap)
	local me = snap.me
	local rivals = snap.rivals or {}
	local r = {
		time = snap.time,
		target = nil, distance = math.huge, angle = 0, band = "out",
		threats = {},          -- ataques rivales en fase windup o active, con tiempo hasta impacto
		mostUrgent = nil,
		punish = nil,          -- rival en recuperación al alcance
		trapped = false,
		hpRatio = me.hp / math.max(me.maxHp, 1),
		staminaRatio = me.stamina / 100,
		advantage = 0,
		disadvantage = false,
		nearby = 0,
		matchup = 0,
		rivalAttacking = false,
	}

	for _, o in ipairs(rivals) do
		if not o.dead then
			local d = dist(me, o)
			if d < r.distance then
				r.distance = d
				r.target = o
			end
			if d <= 14 then r.nearby = r.nearby + 1 end

			-- Amenaza: el rival está en preparación o en el golpe activo.
			if o.action and (o.phase == "windup" or o.phase == "active") then
				local cfg = Config.Actions[o.action]
				local left = o.phase == "windup" and (cfg.windup - o.phaseT) + cfg.active or (cfg.active - o.phaseT)
				left = math.max(left, 0)
				local heavy = o.action == "HeavyAttack" or o.action == "Ultimate"
				local threat = {
					rival = o, action = o.action, heavy = heavy, distance = d,
					eta = (o.phase == "windup") and (cfg.windup - o.phaseT) or 0,
					window = left,
					severity = (o.action == "Ultimate" and 2.6) or (heavy and 1.7) or 1.0,
				}
				threat.urgency = threat.severity / math.max(threat.eta + 0.05, 0.05)
				if d <= Weapons.Get(o.weaponId).reach * 1.6 then
					table.insert(r.threats, threat)
				end
			end

			-- Castigo: el rival está recuperándose y yo estoy al alcance.
			if o.action and o.phase == "recovery" and d <= Weapons.Get(me.weaponId).reach * 1.2 then
				local cfg = Config.Actions[o.action]
				local left = cfg.recovery - o.phaseT
				if not r.punish or d < r.punish.distance then
					r.punish = { rival = o, distance = d, windowLeft = left }
				end
			end
		end
	end

	table.sort(r.threats, function(a, b) return a.urgency > b.urgency end)
	r.mostUrgent = r.threats[1]
	r.rivalAttacking = r.mostUrgent ~= nil

	if r.target then
		r.angle = Perception.RelativeAngle(me, r.target)
		r.band = Perception.RangeBand(r.distance, me.weaponId)
		r.matchup = Weapons.Matchup(me.weaponId, r.target.weaponId)
	end

	-- Acorralado: un muro (o el borde de la arena) detrás de mí.
	local arena = snap.arenaHalf or 28
	local back = me.facing + math.pi
	local bx, bz = me.x + math.cos(back) * 3, me.z + math.sin(back) * 3
	r.trapped = math.abs(bx) > arena or math.abs(bz) > arena

	-- Ventaja: vida relativa, energía y superioridad de arma.
	local hpE = (r.target and r.target.hp / math.max(r.target.maxHp, 1)) or 1
	local raw = (r.hpRatio - hpE) * 0.8 + (r.staminaRatio - ((r.target and r.target.stamina or 100) / 100)) * 0.3
	raw = raw + r.matchup * 0.3
	if r.trapped then raw = raw - 0.25 end
	if r.nearby > 1 then raw = raw - 0.2 * (r.nearby - 1) end
	r.advantage = math.max(-1, math.min(1, raw))
	r.disadvantage = r.advantage < -0.25 or (r.hpRatio < 0.3 and r.nearby > 0)

	return r
end

return Perception
