local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 3, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local lines = 0
for i = 1, 600 do
	d:Step()
	if i % 60 == 0 then
		local dist = math.sqrt((d.me.x-d.rival.x)^2 + (d.me.z-d.rival.z)^2)
		local it = d.lastIntent
		print(string.format("t=%.1f IA(%.1f,%.1f) face=%.2f | R(%.1f,%.1f) face=%.2f | dist=%.2f | act=%s loco=%s",
			d.elapsed, d.me.x, d.me.z, d.me.facing, d.rival.x, d.rival.z, d.rival.facing, dist,
			it and it.action or "-", it and it.locomotion and it.locomotion.kind or "-"))
	end
end
