local Perception = RT.require(RT.core.Perception)
local Decision = RT.require(RT.core.Decision)
local Memory = RT.require(RT.core.Memory)
local Styles = RT.require(RT.core.Styles)
local Personality = RT.require(RT.core.Personality)
local Config = RT.require(RT.core.Config)

local function me(over)
	local t = { id = "IA", x = 0, z = 0, facing = 0, weaponId = "Espada", hp = 100, maxHp = 100,
		stamina = 100, ult = 0, comboStep = 0, counterWindow = 0, locked = nil, action = nil }
	for k, v in pairs(over or {}) do t[k] = v end
	return t
end
local function rival(over)
	local t = { id = "R", x = 3, z = 0, facing = math.pi, weaponId = "Espada", hp = 100, maxHp = 100,
		stamina = 100, action = nil, phase = nil, phaseT = 0, dead = false }
	for k, v in pairs(over or {}) do t[k] = v end
	return t
end
local function decide(m, r, time)
	local a = Perception.Analyze({ me = m, rivals = { r }, time = time })
	return Decision.Choose({ analysis = a, me = m, style = Styles.Get("Equilibrado"),
		personality = Personality.Get("Disciplinado"), difficulty = Config.Difficulty.Pesadilla,
		cooldowns = {}, memory = Memory.new(), rng = function() return 0.5 end, lastAttackAge = 10 }), a
end

-- A: rival con golpe pesado en windup, a 2 studs -> debe responder con defensa (no atacar).
local d1, a1 = decide(me(), rival({ action = "HeavyAttack", phase = "windup", phaseT = 0.1 }), 1)
print("A heavy windup -> " .. d1.action .. " (threat=" .. tostring(a1.mostUrgent ~= nil) .. ")")
-- B: sin nada, rival quieto a 3 studs -> no debe lanzar un golpe pesado al azar.
local d2 = decide(me(), rival({ x = 12 }), 1)
print("B rival lejano -> " .. d2.action)
-- C: rival en recuperación tras golpe ligero, a 2 studs -> castigo.
local d3, a3 = decide(me(), rival({ action = "LightAttack", phase = "recovery", phaseT = 0.05 }), 1)
print("C recuperación -> " .. d3.action .. " (punish=" .. tostring(a3.punish ~= nil) .. ")")
print("movement C: (ahora lo calcula Brain; ver brain_move_test)")
