-- Regresión: la esquiva debe calcularse con el tiempo real restante, no con el retrasado.
local Brain = RT.require(RT.core.Brain)
local Memory = RT.require(RT.core.Memory)
local b = Brain.new({ styleId = "Equilibrado", difficultyId = "Pesadilla" })
b.rng = function() return 0.5 end
b:setMode("auto")
local function snap(t, attackStart)
	return { time = t, dt = 0.05,
		self = { pos = {x=0,y=0,z=0}, facing = {x=0,y=0,z=-1}, hp = 100, maxHp = 100, stamina = 100, maxStamina = 100, ult = 0 },
		enemies = { { id = "E", pos = {x=0,y=0,z=-3}, hp = 100, maxHp = 100,
			attack = { kind = "light", startedAt = attackStart, eta = 0.4 } } },
		walls = { nearbyCount = 0, blockedBehind = false } }
end
-- Golpe que impacta en t=2.0. Con reacción Pesadilla (0.12 s) la IA debe decidir a t≈1.8.
local decisionTime, intent
for i = 0, 60 do
	local t = 1.5 + i * 0.05
	local r = b:tick(snap(t, 1.6), t)
	if r then decisionTime = t; intent = r; break end
end
check = function(name, cond, d) print((cond and "  ok   " or "  FAIL ") .. name .. (d and (" -> " .. tostring(d)) or "")) end
check("decide antes del impacto", intent ~= nil and decisionTime < 2.0, decisionTime)
check("la esquiva sigue siendo una respuesta válida", intent and (intent.action == "Dodge" or intent.action == "Block" or intent.action == "Sidestep"), intent and intent.action)
local n = 0
for _, e in ipairs(b.memory.enemies["E"] and b.memory.enemies["E"].attacks or {}) do n = n + 1 end
check("un único ataque se registra una sola vez", n == 1, n)
