local Combat = RT.require(RT.core.Combat)
local c = Combat.new(1)
local a = c:add(Combat.newFighter({ id = "A", x = 0, z = 0, facing = 0, weapon = "Espada" }))
local b = c:add(Combat.newFighter({ id = "B", x = 3, z = 0, facing = math.pi, weapon = "Espada" }))
print("start LightAttack:", c:startAction(a, "LightAttack"))
for i = 1, 40 do c:step(0.02) end
print("B hp after light:", b.hp, "events:", #c.events)
for _, e in ipairs(c.events) do io.write(e.kind, " ") end print()
