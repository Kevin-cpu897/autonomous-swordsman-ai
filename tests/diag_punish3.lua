local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local n = 0
while not d.ended and d.elapsed < 40 and n < 2 do
	d:Step()
	local r = d.rival
	if r.action and r.phase == "recovery" and d.elapsed > 5 then
		local a = d.lastIntent and d.lastIntent.analysis
		if a and a.punish then
			n = n + 1
			print(string.format("t=%.2f rivalPhase=%s punishWindowLeft=%.2f | threatActive=%s", d.elapsed, r.phase, a.punish.windowLeft, tostring(a.mostUrgent ~= nil)))
			print("  cooldowns LightAttack:", d.brain:remainingCooldowns(d.elapsed).LightAttack)
		end
	end
end
