local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local bad, good = 0, 0
while not d.ended and d.elapsed < 40 do
	d:Step()
	local a = d.lastIntent and d.lastIntent.analysis
	if a and a.punish and a.mostUrgent then
		local ph = a.mostUrgent.rival.phase
		if ph == "recovery" then bad = bad + 1 else good = good + 1 end
	end
end
print(string.format("ventanas con castigo Y amenaza: %d (amenaza de fase recovery: %d)", good + bad, bad))
