local Combat = RT.require(RT.core.Combat)
local Brain = RT.require(RT.core.Brain)
local Bridge = RT.require(RT.core.Bridge)

local c = Combat.new(3)
c:add(Combat.newFighter({ id = "IA", x = -2, z = 0, facing = 0, weapon = "Espada" }))
c:add(Combat.newFighter({ id = "R", x = 2, z = 0, facing = math.pi, weapon = "Espada" }))
local brain = Brain.new({ difficultyId = "Pesadilla" })
brain:setMode("auto")
local bridge = Bridge.new(c, brain, "IA")

-- La IA ataca ligeramente; el rival no hace nada.
c:startAction(c:get("IA"), "LightAttack")
for i = 1, 60 do c:step(0.02); bridge:Process() end
print("memoria LightAttack hits:", brain.memory:stat("LightAttack").hits)
print("victoria matchup Espada>Espada:", brain.memory.matchups["Espada>Espada"] and brain.memory.matchups["Espada>Espada"].n or 0)

-- El rival ataca a la IA y la IA no reacciona: debe aprender un "hurt".
c = Combat.new(4)
local ia = c:add(Combat.newFighter({ id = "IA", x = -2, z = 0, facing = 0, weapon = "Espada" }))
c:add(Combat.newFighter({ id = "R", x = -1, z = 0, facing = math.pi, weapon = "Hacha" }))
brain = Brain.new({ difficultyId = "Pesadilla" })
bridge = Bridge.new(c, brain, "IA")
c:startAction(c:get("R"), "HeavyAttack")
for i = 1, 80 do c:step(0.02); bridge:Process() end
print("IA recibió daño:", ia.hp < 100, "hurt registrado en fallos:", #brain.memory.mistakes)
