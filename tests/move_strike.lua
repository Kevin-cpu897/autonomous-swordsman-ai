local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local started, whiffs, hits, dodgedByRival, parriedByRival = 0, 0, 0, 0, 0
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	d:Run()
	for _, e in ipairs(d.eventLog) do
		if e.kind == "start" and e.who == "IA" and (e.action == "LightAttack" or e.action == "HeavyAttack") then started = started + 1 end
		if e.kind == "whiff" and e.who == "IA" then whiffs = whiffs + 1 end
		if e.kind == "hit" and e.by == "IA" then hits = hits + 1 end
		if e.kind == "dodged" and e.by == "IA" then dodgedByRival = dodgedByRival + 1 end
		if e.kind == "parried" and e.by == "IA" then parriedByRival = parriedByRival + 1 end
	end
end
print(string.format("ataques iniciados por IA: %d | conectan: %d | fallan al aire: %d | esquivados por rival: %d | parados por rival: %d",
	started, hits, whiffs, dodgedByRival, parriedByRival))
