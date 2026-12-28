local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local Weapons = RT.require(RT.core.Weapons)
local outOfRange, inRange, inRangeAttacked, dists = 0, 0, 0, {}
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	while not d.ended and d.elapsed < 60 do
		d:Step()
		local r = d.rival
		if r.action and r.phase == "recovery" then
			local dist = math.sqrt((r.x-d.me.x)^2+(r.z-d.me.z)^2)
			local reach = Weapons.Get("Espada").reach
			if dist > reach then outOfRange = outOfRange + 1
			else
				inRange = inRange + 1
				if d.lastIntent and (d.lastIntent.action == "LightAttack" or d.lastIntent.action == "HeavyAttack") then inRangeAttacked = inRangeAttacked + 1 end
			end
			if #dists < 8 then dists[#dists+1] = string.format("%.1f", dist) end
		end
	end
end
print(string.format("ventanas fuera de alcance (>6.0): %d | dentro de alcance: %d | de esas, IA ataca: %d", outOfRange, inRange, inRangeAttacked))
print("distancias muestra:", table.concat(dists, " "))
