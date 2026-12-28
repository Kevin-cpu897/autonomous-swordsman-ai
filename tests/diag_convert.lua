local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local strikesDodged, convertedWithin = 0, 0
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	local counted = {}
	local pendingUntil = nil
	while not d.ended and d.elapsed < 40 do
		d:Step()
		for _, e in ipairs(d.eventLog) do
			if e.kind == "dodged" and e.who == "IA" then
				local key = tostring(e.by) .. ":" .. string.format("%.2f", e.time)
				-- un golpe esquivado produce eventos en frames contiguos: se cuenta una vez por ventana de 0.3 s
				if not pendingUntil or d.elapsed > pendingUntil then
					strikesDodged = strikesDodged + 1
					pendingUntil = d.elapsed + 0.3
				end
				pendingUntil = d.elapsed + 0.3
				counted[#counted + 1] = true
				pendingUntil = pendingUntil
				d._lastDodge = d.elapsed
			end
		end
		if d._lastDodge and d.lastIntent and (d.lastIntent.action == "LightAttack" or d.lastIntent.action == "HeavyAttack")
			and d.elapsed - d._lastDodge < 0.8 then
			convertedWithin = convertedWithin + 1
			d._lastDodge = nil
		end
		d.eventLog = {}
	end
end
print(string.format("golpes esquivados (ventanas de 0.3 s): %d | ataques dentro de 0.8 s tras esquivar: %d", strikesDodged, convertedWithin))
