-- Combat.lua
-- Motor de combate propio y determinista. Lo usan las pruebas, la simulación de
-- entrenamiento y, en Roblox, el adaptador que traduce posiciones reales a este estado.
--
-- Modelo: cada luchador tiene posición 2D (x, z), orientación, vida, energía,
-- una acción en curso con fases (windup -> active -> recovery) y estados de defensa.
-- El motor resuelve colisiones de golpes, bloqueos, esquivas, paradas y contraataques.
--
-- Nada aquí depende de Roblox. Eso permite probarlo al 100% fuera de Studio.

local Config = require(script.Parent.Config)
local Weapons = require(script.Parent.Weapons)

local Combat = {}
Combat.__index = Combat

local C = Config.Combat

local function clamp(x, a, b) if x < a then return a elseif x > b then return b else return x end end
local function dist(a, b) local dx, dz = a.x - b.x, a.z - b.z; return math.sqrt(dx * dx + dz * dz) end
local function angleTo(from, to) return math.atan(to.z - from.z, to.x - from.x) end
local function wrap(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end
Combat.Distance = dist

-- Crea un luchador. opts: { id, x, z, weapon, maxHp, team }
function Combat.newFighter(opts)
	local weapon = Weapons.Get(opts.weapon or "Espada")
	return {
		id = opts.id,
		team = opts.team or opts.id,
		weaponId = weapon.id,
		x = opts.x or 0, z = opts.z or 0,
		facing = opts.facing or 0,          -- ángulo en radianes (0 = +X)
		hp = opts.maxHp or C.maxHp,
		maxHp = opts.maxHp or C.maxHp,
		stamina = C.maxStamina,
		ult = 0,
		-- Acción en curso.
		action = nil,                       -- nombre
		phase = nil,                        -- "windup" | "active" | "recovery" | nil
		phaseT = 0,                         -- tiempo transcurrido en la fase
		hasHit = false,                     -- el golpe activo ya conectó
		comboStep = 0,                      -- golpes ligeros encadenados
		comboT = 0,                         -- tiempo desde el último golpe del combo
		-- Defensa y estados.
		blocking = false,
		blockT = 0,
		iframes = 0,                        -- tiempo restante de invulnerabilidad
		hitstun = 0,                        -- tiempo que no puede actuar tras un golpe
		parryStun = 0,                      -- aturdido por haber sido parado
		counterWindow = 0,                  -- tiempo para contraatacar tras parar/esquivar
		lastDodgeT = -math.huge,
		locked = nil,                       -- id del objetivo fijado con T
		lockT = 0,
		cooldowns = {},                     -- acción -> segundos restantes
		dead = false,
		t = 0,
	}
end

function Combat.new(seed)
	local self = setmetatable({}, Combat)
	self.fighters = {}
	self.time = 0
	self.events = {}                       -- eventos del último paso (para aprendizaje y registro)
	self.seed = seed or 1
	self.rngState = self.seed
	return self
end

-- Generador pseudoaleatorio determinista (LCG), para que las simulaciones se puedan repetir.
function Combat:rand()
	self.rngState = (self.rngState * 1103515245 + 12345) % 2147483648
	return self.rngState / 2147483648
end

function Combat:add(f)
	self.fighters[f.id] = f
	return f
end

function Combat:get(id) return self.fighters[id] end

function Combat:others(f)
	local list = {}
	for id, o in pairs(self.fighters) do
		if id ~= f.id and not o.dead then table.insert(list, o) end
	end
	table.sort(list, function(a, b) return a.id < b.id end)
	return list
end

function Combat:emit(kind, data)
	data = data or {}
	data.kind = kind
	data.time = self.time
	table.insert(self.events, data)
end

-- Regla única de disponibilidad. startAction y la IA la usan, así la IA nunca
-- decide algo que el motor va a rechazar. Devuelve true o false, y un motivo.
function Combat:canStart(f, name)
	local cfg = Config.Actions[name]
	if not cfg then return false, "desconocida" end
	if f.dead then return false, "muerto" end
	if f.action then return false, "ocupado" end
	if f.hitstun > 0 or f.parryStun > 0 then return false, "aturdido" end
	if (f.cooldowns[name] or 0) > 0 then return false, "cooldown" end
	if cfg.cost and cfg.cost > 0 and f.stamina < cfg.cost then return false, "energia" end
	if name == "Ultimate" and f.ult < C.ultMax then return false, "ult" end
	return true
end

-- Inicia una acción si el luchador puede actuar. Devuelve true si empezó.
function Combat:startAction(f, name)
	if not self:canStart(f, name) then return false end
	local cfg = Config.Actions[name]

	if cfg.cost and cfg.cost > 0 then f.stamina = f.stamina - cfg.cost end
	if name == "Ultimate" then f.ult = 0 end
	if cfg.cooldown and cfg.cooldown > 0 then f.cooldowns[name] = cfg.cooldown end

	if cfg.class == "attack" or name == "Ultimate" then
		f.action = name
		f.phase = "windup"
		f.phaseT = 0
		f.hasHit = false
		-- Combos: un golpe ligero dentro de la ventana continúa la cadena.
		if name == "LightAttack" then
			if f.comboT > 0 and f.comboT <= Config.Combo.window then
				f.comboStep = math.min(f.comboStep + 1, #Config.Combo.multipliers)
			else
				f.comboStep = 0
			end
		else
			f.comboStep = 0
		end
		self:emit("start", { who = f.id, action = name, combo = f.comboStep })
		return true
	end

	-- Defensas y movimiento: efectos inmediatos.
	if name == "Block" then
		f.blocking = true
		f.blockT = cfg.duration
		self:emit("start", { who = f.id, action = name })
	elseif name == "Dodge" or name == "Sidestep" then
		f.iframes = cfg.iframes
		f.lastDodgeT = self.time
		f.dodgeDir = (name == "Dodge") and -1 or 1
		f.dodgeT = cfg.duration
		f.dodgeDist = cfg.distance
		f.dodgeAction = name
		f.counterWindow = Config.Timing.dodgeWindowMax
		self:emit("start", { who = f.id, action = name })
	elseif name == "Jump" then
		f.iframes = cfg.iframes
		f.jumpT = cfg.duration
		self:emit("start", { who = f.id, action = name })
	elseif name == "LockOn" then
		local best, bestD = nil, math.huge
		for _, o in ipairs(self:others(f)) do
			local d = dist(f, o)
			if d < bestD then best, bestD = o, d end
		end
		f.locked = best and best.id or nil
		f.lockT = cfg.duration
		self:emit("start", { who = f.id, action = name, target = f.locked })
	end
	return true
end

-- Daño: aplica defensa, parada, esquiva y ultimate.
-- Devuelve el resultado: "blocked" | "parried" | "dodged" | "hit" | "ignored".
function Combat:resolveHit(attacker, defender, atk)
	if defender.dead then return "ignored" end

	-- Esquiva con iframes: no hay daño.
	if defender.iframes > 0 then
		self:emit("dodged", { who = defender.id, by = attacker.id, action = atk.action, perfect = defender.iframes > 0.15 })
		attacker.comboT = 0
		defender.counterWindow = Config.Timing.dodgeWindowMax
		defender.ult = defender.ult + 2
		return "dodged"
	end

	-- Bloqueo: si está bloqueando y mira al atacante.
	if defender.blocking and not atk.guardBreak then
		local face = wrap(angleTo(defender, attacker) - defender.facing)
		if math.abs(face) < math.rad(100) then
			local cfgB = Config.Actions.Block
			local damage = atk.damage * (1 - cfgB.reduction)
			local weaponDef = Weapons.Get(defender.weaponId)
			damage = damage * (1 - weaponDef.parryBonus * 0.3)
			defender.stamina = defender.stamina - damage * C.blockDrain
			if defender.stamina < 0 then
				-- Sin energía: el bloqueo se rompe y recibe el daño completo.
				defender.blocking = false
				defender.hp = defender.hp - atk.damage
				defender.hitstun = C.hitstunLight
				defender.stamina = 0
				self:emit("guardbreak", { who = defender.id, by = attacker.id, damage = atk.damage })
				return "hit"
			end
			-- Parada perfecta: bloqueo recién activado y el golpe llega con un contraataque posible.
			if defender.blockT >= Config.Actions.Block.duration - 0.2 and atk.heavy ~= true then
				attacker.parryStun = C.parryStun
				attacker.action, attacker.phase = nil, nil
				defender.counterWindow = C.parryCounterWindow
				self:emit("parried", { who = defender.id, by = attacker.id, action = atk.action })
				return "parried"
			end
			defender.hp = defender.hp - damage
			defender.ult = defender.ult + damage * C.ultFromDamageTaken
			attacker.ult = attacker.ult + damage * C.ultFromDamageDealt * 0.5
			self:emit("blocked", { who = defender.id, by = attacker.id, action = atk.action, damage = damage })
			return "blocked"
		end
	end

	-- Golpe limpio.
	local damage = atk.damage
	defender.hp = defender.hp - damage
	defender.hitstun = (atk.heavy and C.hitstunHeavy or C.hitstunLight)
	if defender.action and defender.phase == "recovery" then defender.action = nil end
	if defender.action and defender.phase == "windup" and atk.heavy then
		-- Un golpe pesado interrumpe la preparación.
		defender.action, defender.phase = nil, nil
	end
	attacker.ult = attacker.ult + damage * C.ultFromDamageDealt
	defender.ult = defender.ult + damage * C.ultFromDamageTaken
	self:emit("hit", { who = defender.id, by = attacker.id, action = atk.action, damage = damage, combo = atk.combo })
	if defender.hp <= 0 then
		defender.hp = 0
		defender.dead = true
		self:emit("death", { who = defender.id, by = attacker.id })
	end
	return "hit"
end

-- Golpe: en la fase active, el golpe busca al rival en alcance y en ángulo.
function Combat:tryStrike(f)
	local name = f.action
	local cfg = Config.Actions[name]
	local w = Weapons.Get(f.weaponId)
	local reach = w.reach * ((name == "Ultimate") and cfg.reachMult or 1)
	local target = f.locked and self.fighters[f.locked] or nil
	local candidates = target and { target } or self:others(f)
	for _, o in ipairs(candidates) do
		if not o.dead and dist(f, o) <= reach then
			local face = wrap(angleTo(f, o) - f.facing)
			if math.abs(face) < math.rad(70) then
				local base = cfg.damage or C.maxHp
				local mult = 1
				if name == "LightAttack" then mult = Config.Combo.multipliers[f.comboStep + 1] or 1 end
				if name == "HeavyAttack" then mult = w.heavyMult end
				if name == "LightAttack" then mult = mult * (w.damage / 8) end
				local damage = base * mult
				-- Golpe de pared/borde: no aplica en este motor.
				local outcome = self:resolveHit(f, o, {
					action = name, damage = damage, heavy = (name == "HeavyAttack" or name == "Ultimate"),
					guardBreak = (cfg.guardBreak or 0) > 0 and (self:rand() < cfg.guardBreak * w.guardBreak),
					combo = f.comboStep,
				})
				f.hasHit = true
				if outcome == "hit" then
					f.comboT = 0
				end
				if outcome == "parried" then
					f.counterWindow = C.parryCounterWindow
				end
				return outcome
			end
		end
	end
	return nil
end

-- Avanza una acción en curso.
function Combat:updateAction(f, dt)
	if not f.action then return end
	local cfg = Config.Actions[f.action]
	f.phaseT = f.phaseT + dt
	if f.phase == "windup" and f.phaseT >= cfg.windup then
		f.phase, f.phaseT = "active", 0
	end
	if f.phase == "active" then
		if not f.hasHit then
			local res = self:tryStrike(f)
			if res == "parried" then f.action, f.phase = nil, nil; return end
		end
		if f.phaseT >= cfg.active then
			f.phase, f.phaseT = "recovery", 0
		end
	end
	if f.phase == "recovery" and f.phaseT >= cfg.recovery then
		if not f.hasHit then self:emit("whiff", { who = f.id, action = f.action }) end
		f.action, f.phase = nil, nil
	end
end

-- Un paso de simulación de dt segundos.
function Combat:step(dt)
	self.events = {}
	self.time = self.time + dt
	for _, f in pairs(self.fighters) do
		if not f.dead then
			f.t = f.t + dt
			for k, v in pairs(f.cooldowns) do
				f.cooldowns[k] = math.max(0, v - dt)
			end
			f.comboT = f.comboT + dt
			f.iframes = math.max(0, f.iframes - dt)
			f.hitstun = math.max(0, f.hitstun - dt)
			f.parryStun = math.max(0, f.parryStun - dt)
			f.counterWindow = math.max(0, f.counterWindow - dt)
			f.lockT = math.max(0, f.lockT - dt)
			if f.lockT <= 0 then f.locked = f.locked and f.locked or nil end
			if f.blocking then
				f.blockT = f.blockT - dt
				if f.blockT <= 0 then f.blocking = false end
			end
			if f.dodgeT then
				f.dodgeT = f.dodgeT - dt
				if f.dodgeT <= 0 then f.dodgeT = nil end
			end
			if f.jumpT then
				f.jumpT = f.jumpT - dt
				if f.jumpT <= 0 then f.jumpT = nil end
			end

			-- Energía: se regenera más despacio mientras se ataca o se bloquea.
			local regen = C.staminaRegen
			if f.action then regen = C.staminaRegenBusy end
			if f.blocking then regen = C.staminaRegenBlock end
			f.stamina = clamp(f.stamina + regen * dt, 0, C.maxStamina)

			self:updateAction(f, dt)
		end
	end

	-- Desplazamientos de esquiva.
	for _, f in pairs(self.fighters) do
		if f.dodgeT and not f.dead then
			local step = (f.dodgeDist / Config.Actions[f.dodgeAction].duration) * dt
			local dir = f.dodgeDir or -1
			f.x = f.x + math.cos(f.facing + math.pi / 2) * dir * step
			f.z = f.z + math.sin(f.facing + math.pi / 2) * dir * step
		end
	end

		self:separate()

	-- Mantener dentro de la arena.
	for _, f in pairs(self.fighters) do
		f.x = clamp(f.x, -C.arenaHalf, C.arenaHalf)
		f.z = clamp(f.z, -C.arenaHalf, C.arenaHalf)
	end
end

-- Radio de cuerpo: dos luchadores no pueden ocupar el mismo sitio.
-- Se separan a partes iguales hasta quedar a bodyRadius * 2 de distancia.
function Combat:separate()
	local list = {}
	for _, f in pairs(self.fighters) do if not f.dead then table.insert(list, f) end end
	table.sort(list, function(a, b) return a.id < b.id end)
	local minD = C.bodyRadius * 2
	for i = 1, #list do
		for j = i + 1, #list do
			local a, b = list[i], list[j]
			local dx, dz = b.x - a.x, b.z - a.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < minD then
				if d < 1e-4 then dx, dz, d = 1, 0, 1 end
				local push = (minD - d) / 2
				local nx, nz = dx / d, dz / d
				a.x, a.z = a.x - nx * push, a.z - nz * push
				b.x, b.z = b.x + nx * push, b.z + nz * push
			end
		end
	end
end

-- Mueve y gira a un luchador hacia un destino (la IA y el jugador usan esto).
-- move: { speed = number, dx, dz } o nil. turnTo: ángulo o nil.
function Combat:moveFighter(f, dt, move, turnTo)
	if f.dead then return end
	local busy = f.action ~= nil or f.hitstun > 0 or f.parryStun > 0
	if turnTo then
		local rate = (f.locked and C.lockTurnRate or C.turnRate) * (busy and C.busyTurnFactor or 1)
		local d = wrap(turnTo - f.facing)
		local maxStep = rate * dt
		f.facing = wrap(f.facing + clamp(d, -maxStep, maxStep))
	end
	if move and move.speed and move.speed > 0 and not busy and not f.blocking then
		local mx, mz = move.dx or 0, move.dz or 0
		local len = math.sqrt(mx * mx + mz * mz)
		if len > 1e-6 then
			f.x = f.x + (mx / len) * move.speed * dt
			f.z = f.z + (mz / len) * move.speed * dt
		end
	end
	f.x = clamp(f.x, -C.arenaHalf, C.arenaHalf)
	f.z = clamp(f.z, -C.arenaHalf, C.arenaHalf)
end

-- Estado observable de un luchador: lo que la IA puede "ver" del rival.
function Combat:observe(id)
	local f = self.fighters[id]
	if not f then return nil end
	return {
		id = f.id, x = f.x, z = f.z, facing = f.facing,
		hp = f.hp, maxHp = f.maxHp, stamina = f.stamina, ult = f.ult,
		action = f.action, phase = f.phase, phaseT = f.phaseT,
		blocking = f.blocking, iframes = f.iframes, hitstun = f.hitstun,
		parryStun = f.parryStun, counterWindow = f.counterWindow,
		comboStep = f.comboStep, weaponId = f.weaponId, dead = f.dead,
		locked = f.locked,
	}
end

return Combat
