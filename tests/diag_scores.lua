local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local shown = 0
while not d.ended and d.elapsed < 30 and shown < 6 do
	d:Step()
	local it = d.lastIntent
	if it and it.analysis and it.analysis.mostUrgent and shown < 6 then
		shown = shown + 1
		local t = it.analysis.mostUrgent
		local sc = {}
		for k, v in pairs(it.scores or {}) do sc[#sc+1] = string.format("%s=%.2f", k, v) end
		table.sort(sc)
		print(string.format("t=%.2f amenaza %s eta=%.2f heavy=%s | elegida=%s | %s", d.elapsed, t.action, t.eta, tostring(t.heavy), it.action, table.concat(sc, " ")))
	end
end
