local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local shown = 0
while not d.ended and d.elapsed < 60 and shown < 3 do
	d:Step()
	local r = d.rival
	if r.action and r.phase == "recovery" and d.lastIntent and d.lastIntent.scores and d.elapsed > 3 then
		shown = shown + 1
		local it = d.lastIntent
		local a = it.analysis
		print(string.format("t=%.2f punish=%s windowLeft=%.2f band=%s dist=%.2f | elegida=%s", d.elapsed,
			tostring(a.punish ~= nil), a.punish and a.punish.windowLeft or -1, a.band, a.distance, it.action))
		local k = {} for n in pairs(it.scores) do k[#k+1] = n end table.sort(k)
		for _, n in ipairs(k) do print(string.format("   %-12s %.2f", n, it.scores[n])) end
	end
end
