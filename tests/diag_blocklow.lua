local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local dec = { Block = 0, Dodge = 0, Sidestep = 0 }
local low = { Block = 0, Dodge = 0, Sidestep = 0 }
local lastIntent = nil
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	while not d.ended and d.elapsed < 40 do
		local before = d.brain.lastDecisionAt
		d:Step()
		local it = d.lastIntent
		-- sólo contamos una decisión cuando el cerebro decidió de nuevo
		if it and d.brain.lastDecisionAt ~= before and dec[it.action] then
			dec[it.action] = dec[it.action] + 1
			if d.me.stamina < 30 then low[it.action] = low[it.action] + 1 end
		end
	end
end
for _, k in ipairs({ "Block", "Dodge", "Sidestep" }) do
	print(string.format("%-9s decididas %4d  con energía <30: %4d", k, dec[k], low[k]))
end
