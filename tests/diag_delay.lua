local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local agree, disagree = 0, 0
local shown = 0
while not d.ended and d.elapsed < 40 do
	d:Step()
	local r = d.rival
	local last = d.brain.snapshots[#d.brain.snapshots]
	if r.action and r.phase == "recovery" and last and d.elapsed > 3 then
		local seenPhase = last.snap.rivals[1] and last.snap.rivals[1].phase
		if seenPhase == "recovery" then agree = agree + 1 else
			disagree = disagree + 1
			if shown < 4 then shown = shown + 1; print(string.format("t=%.2f live=recovery  percibido=%s  delay=%.3f", d.elapsed, tostring(seenPhase), d.brain:difficulty().reactionTime)) end
		end
	end
end
print("de acuerdo:", agree, " en desacuerdo:", disagree)
