local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local Perception = RT.require(RT.core.Perception)
local n, inCone, angles = 0, 0, {}
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	while not d.ended and d.elapsed < 60 do
		d:Step()
		local r = d.rival
		if r.action and r.phase == "recovery" then
			n = n + 1
			local ang = Perception.RelativeAngle(d.combat:observe("IA"), d.combat:observe("R"))
			if math.abs(ang) < math.rad(70) then inCone = inCone + 1 end
			if #angles < 8 then angles[#angles+1] = string.format("%.0f", math.deg(ang)) end
		end
	end
end
print(string.format("ventanas: %d | rival dentro del cono de 70°: %d", n, inCone))
print("ángulos (grados, muestra):", table.concat(angles, " "))
