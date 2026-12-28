-- Benchmark honesto. Separa KO de victorias por tiempo y marca combates pasivos.
-- Una victoria por desempate de vida NO es una victoria limpia: se reporta aparte.
local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)

local M = {}

-- Ejecuta N duelos y devuelve estadísticas agregadas.
-- opts.mine / opts.rival = { style, weapon, memory, personality, difficulty }
function M.run(games, opts, seedBase)
	local r = { games = games, koWins = 0, timeWins = 0, koLosses = 0, timeLosses = 0,
		dealt = 0, taken = 0, dodges = 0, blocks = 0, parries = 0, whiffs = 0, passive = 0, memory = opts.memory }
	for i = 1, games do
		local seed = (seedBase or 1) + i
		local rivalBrain = Brain.new({ styleId = opts.rival.style, personalityId = opts.rival.personality or "Orgulloso",
			difficultyId = opts.rival.difficulty or "Dificil", weaponId = opts.rival.weapon })
		if opts.rival.memory then rivalBrain.memory = opts.rival.memory end
		local d = Duel.new({ seed = seed, myWeapon = opts.mine.weapon, rivalWeapon = opts.rival.weapon,
			brainOpts = { styleId = opts.mine.style, personalityId = opts.mine.personality or "Disciplinado",
				difficultyId = opts.mine.difficulty or "Dificil", memory = r.memory },
			rivalBrain = rivalBrain })
		d:Run()
		local dealt, taken = 0, 0
		for _, e in ipairs(d.eventLog) do
			if e.kind == "hit" and e.by == "IA" then dealt = dealt + 1 end
			if e.kind == "hit" and e.by == "R" then taken = taken + 1 end
			if e.kind == "dodged" and e.who == "IA" then r.dodges = r.dodges + 1 end
			if e.kind == "blocked" and e.who == "IA" then r.blocks = r.blocks + 1 end
			if e.kind == "parried" and e.who == "IA" then r.parries = r.parries + 1 end
			if e.kind == "whiff" and e.who == "IA" then r.whiffs = r.whiffs + 1 end
		end
		r.dealt, r.taken = r.dealt + dealt, r.taken + taken
		if dealt + taken < 4 then r.passive = r.passive + 1 end
		local ko = d.me.dead or d.rival.dead
		if d.winner == "IA" then
			if ko then r.koWins = r.koWins + 1 else r.timeWins = r.timeWins + 1 end
		else
			if ko then r.koLosses = r.koLosses + 1 else r.timeLosses = r.timeLosses + 1 end
		end
		r.memory = d:Finish()
	end
	r.memory = r.memory
	return r
end

function M.line(label, r)
	return string.format("%-34s KO %2d/%2d  porTiempo %2d  pasivos %2d | golpes dados %4.1f  recibidos %4.1f | esq %3d  blq %3d  par %3d",
		label, r.koWins, r.games, r.timeWins, r.passive, r.dealt / r.games, r.taken / r.games, r.dodges, r.blocks, r.parries)
end

return M
