local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local threatFrames, threatWithDefense, rivalHits = 0, 0, 0
local lastThreatKey = nil
while not d.ended and d.elapsed < 60 do
	d:Step()
	local it = d.lastIntent
	local r = d.rival
	if r.action and r.phase == "windup" then
		threatFrames = threatFrames + 1
	end
	if it and it.analysis and it.analysis.mostUrgent then
		local a = it.action
		if a == "Dodge" or a == "Sidestep" or a == "Block" then threatWithDefense = threatWithDefense + 1 end
	end
end
for _, e in ipairs(d.eventLog) do
	if e.kind == "hit" and e.by == "R" then rivalHits = rivalHits + 1 end
end
print(string.format("ventanas de windup del rival: %d | decisiones con defensa ante amenaza: %d | golpes recibidos: %d | ganador %s",
	threatFrames, threatWithDefense, rivalHits, tostring(d.winner)))
