-- La IA contra otra IA (rival con cerebro propio y estilo distinto).
-- Mide si la IA aprendida (memoria acumulada) gana más que la que no recuerda nada.
local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)

local function rivalBrain(styleId, seed)
	local b = Brain.new({ styleId = styleId, personalityId = "Orgulloso", difficultyId = "Dificil" })
	return b
end

local function matchup(myStyle, rivalStyle, games, memData)
	local wins, mem = 0, memData
	for seed = 1, games do
		local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
			brainOpts = { styleId = myStyle, difficultyId = "Dificil", memory = mem },
			rivalBrain = rivalBrain(rivalStyle, seed) })
		d:Run()
		if d.winner == "IA" then wins = wins + 1 end
		mem = d:Finish()
	end
	return wins, mem
end

for _, pair in ipairs({ { "Agresivo", "Defensivo" }, { "Estrategico", "Agresivo" }, { "Contraataque", "Veloz" } }) do
	local w, mem = matchup(pair[1], pair[2], 12, nil)
	print(string.format("%-13s vs %-12s: %2d/12 victorias (con memoria acumulada)", pair[1], pair[2], w))
end
