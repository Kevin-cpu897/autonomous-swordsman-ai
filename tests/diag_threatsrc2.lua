local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local shown = 0
while not d.ended and d.elapsed < 40 and shown < 4 do
	d:Step()
	local a = d.lastIntent and d.lastIntent.analysis
	if a and a.punish and a.mostUrgent then
		shown = shown + 1
		print(string.format("t=%.2f threat: rival=%s action=%s phase=%s eta=%.2f | rivalR phase=%s action=%s | punish from=%s",
			d.elapsed, a.mostUrgent.rival.id, a.mostUrgent.action, a.mostUrgent.rival.phase, a.mostUrgent.eta,
			d.rival.phase, tostring(d.rival.action), a.punish.rival.id))
	end
end
