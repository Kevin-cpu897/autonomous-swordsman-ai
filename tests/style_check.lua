local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local function one(myStyle, rivalStyle, seed)
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = myStyle, difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = rivalStyle, personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	d:Run()
	local hitsIA, hitsR = 0, 0
	for _, e in ipairs(d.eventLog) do
		if e.kind == "hit" and e.by == "IA" then hitsR = hitsR + 1 end
		if e.kind == "hit" and e.by == "R" then hitsIA = hitsIA + 1 end
	end
	return d.winner, hitsR, hitsIA, d.elapsed
end
for _, pair in ipairs({ { "Agresivo", "Defensivo" }, { "Estrategico", "Agresivo" }, { "Contraataque", "Veloz" } }) do
	local w, hr, hi, sum = 0, 0, 0, 0
	for seed = 1, 12 do
		local win, a, b, t = one(pair[1], pair[2], seed)
		if win == "IA" then w = w + 1 end
		hr = hr + a; hi = hi + b; sum = sum + t
	end
	print(string.format("%-13s vs %-12s: victorias %2d/12  golpes dados %4d  recibidos %4d  duración media %.1fs",
		pair[1], pair[2], w, hr, hi, sum / 12))
end
