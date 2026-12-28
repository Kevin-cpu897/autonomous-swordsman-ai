local Combat = RT.require(RT.core.Combat)
local Config = RT.require(RT.core.Config)
-- Caso 1: en mitad de un golpe ligero, ¿se puede bloquear?
local c = Combat.new(1)
local a = c:add(Combat.newFighter({ id = "A", x = 0, z = 0, facing = 0 }))
c:add(Combat.newFighter({ id = "B", x = 2, z = 0, facing = math.pi }))
c:startAction(a, "LightAttack"); c:step(0.05)
print("bloquear durante windup de golpe:", c:startAction(a, "Block"))
-- Caso 2: en hitstun tras recibir un golpe, ¿se puede esquivar?
local d = Combat.new(2)
local x = d:add(Combat.newFighter({ id = "X", x = 0, z = 0, facing = 0 }))
local y = d:add(Combat.newFighter({ id = "Y", x = 2, z = 0, facing = math.pi }))
d:resolveHit(y, x, { action = "LightAttack", damage = 8 }); d:step(0.02)
print("hitstun activo:", x.hitstun > 0, " esquivar en hitstun:", d:startAction(x, "Dodge"))
-- Caso 3: cuántas veces ataca la IA mientras se queda sin defensa (contadores de un duelo)
local Duel = RT.require(RT.core.Duel)
local dd = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada", brainOpts = { difficultyId = "Dificil" } })
local refusedDef, tries = 0, 0
local orig = dd.combat.startAction
dd.combat.startAction = function(self, f, name)
	local ok = orig(self, f, name)
	if f.id == "IA" and (name == "Block" or name == "Dodge" or name == "Sidestep") then
		tries = tries + 1
		if not ok then refusedDef = refusedDef + 1 end
	end
	return ok
end
dd:Run()
print(string.format("defensas intentadas por la IA: %d, rechazadas por el motor: %d", tries, refusedDef))
