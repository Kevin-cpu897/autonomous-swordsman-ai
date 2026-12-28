local Combat = RT.require(RT.core.Combat)
local Weapons = RT.require(RT.core.Weapons)
local bad = 0
for seed = 1, 60 do
	local c = Combat.new(seed)
	local a = c:add(Combat.newFighter({ id = "A", x = -4, z = 0, facing = 0, weapon = Weapons.Order[seed % #Weapons.Order + 1] }))
	local b = c:add(Combat.newFighter({ id = "B", x = 4, z = 0, facing = math.pi, weapon = Weapons.Order[(seed * 3) % #Weapons.Order + 1] }))
	for step = 1, 6000 do
		for _, f in ipairs({ a, b }) do
			if not f.dead then
				if c:rand() < 0.04 then
					local acts = { "LightAttack", "HeavyAttack", "Block", "Dodge", "Sidestep", "Jump" }
					c:startAction(f, acts[math.floor(c:rand() * #acts) + 1])
				end
				local o = (f == a) and b or a
				local dx, dz = o.x - f.x, o.z - f.z
				c:moveFighter(f, 0.02, { speed = 4, dx = dx, dz = dz }, math.atan(dz, dx))
			end
		end
		c:step(0.02)
		for _, f in ipairs({ a, b }) do
			if f.hp ~= f.hp or f.stamina ~= f.stamina or f.x ~= f.x then bad = bad + 1 end
		end
		if a.dead or b.dead then break end
	end
end
print("seeds 60, NaN/corrupt states:", bad)
if bad > 0 then error("estado corrupto") end
