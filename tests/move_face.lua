local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local function wrap(a) while a > math.pi do a = a - 2*math.pi end while a < -math.pi do a = a + 2*math.pi end return a end
local d = Duel.new({ seed = 3, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local errs, n, inCone = {}, 0, 0
for i = 1, 1000 do
	d:Step()
	local bearing = math.atan(d.rival.z - d.me.z, d.rival.x - d.me.x)
	local e = math.abs(wrap(bearing - d.me.facing))
	n = n + 1; errs[#errs+1] = e
	if e < math.rad(70) then inCone = inCone + 1 end
end
table.sort(errs)
print(string.format("frames mirando al rival (cono 70°): %d de %d (%.0f%%) | error mediano %.1f°",
	inCone, n, 100*inCone/n, math.deg(errs[math.floor(#errs/2)])))
print(string.format("facing final=%.2f (no normalizado: %s)", d.me.facing, tostring(d.me.facing > math.pi or d.me.facing < -math.pi)))
