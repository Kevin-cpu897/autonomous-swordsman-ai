local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local Perception = RT.require(RT.core.Perception)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local seen, noThreat, noThreatDist = 0, 0, {}
while not d.ended and d.elapsed < 60 do
	d:Step()
	local r = d.rival
	if r.action and r.phase == "windup" then
		seen = seen + 1
		local a = Perception.Analyze({ me = d.combat:observe("IA"), rivals = { d.combat:observe("R") }, arenaHalf = 28, time = d.elapsed })
		if not a.mostUrgent then
			noThreat = noThreat + 1
			local dd = math.sqrt((r.x-d.me.x)^2+(r.z-d.me.z)^2)
			noThreatDist[#noThreatDist+1] = string.format("%.2f(%s)", dd, a.band)
		end
	end
end
print(string.format("windup frames: %d, perceived as threat: %d, NOT perceived: %d", seen, seen-noThreat, noThreat))
print("distancias sin amenaza (primeras 10):", table.concat(noThreatDist, " ", 1, math.min(10, #noThreatDist)))
