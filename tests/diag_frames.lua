local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local byAction = {}
local frames = 0
local lastDecisionT = nil
while not d.ended and d.elapsed < 60 do
	d:Step()
	local r = d.rival
	if r.action and r.phase == "windup" then
		frames = frames + 1
		local key = "sin_decision_nueva"
		if d.brain.lastDecisionAt == d.elapsed or (lastDecisionT and d.brain.lastDecisionAt ~= lastDecisionT) then
			key = d.lastIntent and d.lastIntent.action or "nil"
		end
		byAction[key] = (byAction[key] or 0) + 1
		lastDecisionT = d.brain.lastDecisionAt
	end
end
local p = {} for k, v in pairs(byAction) do p[#p+1] = k .. "=" .. v end table.sort(p)
print("frames con windup:", frames, "| acción en esos frames:", table.concat(p, " "))
print("cadencia cerebro: dificultad Dificil decisionInterval=", d.brain:difficulty().decisionInterval, " reactionTime=", d.brain:difficulty().reactionTime)
