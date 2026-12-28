local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 3, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
for i = 1, 240 do
	d:Step()
	if i % 40 == 0 and d.lastIntent and d.lastIntent.position then
		local p = d.lastIntent.position
		local pd = math.sqrt((p.x-d.rival.x)^2 + (p.z-d.rival.z)^2)
		local cd = math.sqrt((d.me.x-d.rival.x)^2 + (d.me.z-d.rival.z)^2)
		print(string.format("t=%.1f cur_dist=%.2f  objetivo_dist=%.2f  objetivo=(%.1f,%.1f) score=%.2f stay=%s why=%s loco=%s",
			d.elapsed, cd, pd, p.x, p.z, p.score, tostring(p.stay), table.concat(p.why, ","), d.lastIntent.locomotion.kind))
	end
end
