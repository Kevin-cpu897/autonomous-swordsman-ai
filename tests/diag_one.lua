local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local done = false
while not d.ended and d.elapsed < 60 and not done do
	d:Step()
	local r = d.rival
	if r.action and r.phase == "windup" and d.lastIntent and d.lastIntent.scores and d.elapsed > 2 then
		local it = d.lastIntent
		local t = it.analysis.mostUrgent
		print(string.format("t=%.2f rival=%s phaseT=%.3f eta=%.3f window=%.3f heavy=%s", d.elapsed, r.action, r.phaseT, t.eta, t.window, tostring(t.heavy)))
		print(string.format("me: stamina=%.1f cooldowns Dodge=%s Block=%s action=%s hitstun=%.2f", d.me.stamina,
			tostring(d.brain.cooldowns.Dodge), tostring(d.brain.cooldowns.Block), tostring(d.me.action), d.me.hitstun))
		print("decision:", it.action, "| scores:")
		local keys = {} for k in pairs(it.scores) do keys[#keys+1]=k end table.sort(keys)
		for _, k in ipairs(keys) do print(string.format("   %-12s %.3f", k, it.scores[k])) end
		done = true
	end
end
