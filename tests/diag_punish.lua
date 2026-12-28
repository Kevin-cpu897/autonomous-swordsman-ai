local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local Perception = RT.require(RT.core.Perception)
local windows, used, inRangeNoWindow, rivalRecovery = 0, 0, 0, 0
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	local lastWindow = false
	while not d.ended and d.elapsed < 60 do
		d:Step()
		local r = d.rival
		local open = r.action and r.phase == "recovery"
		if open then rivalRecovery = rivalRecovery + 1 end
		if open and not lastWindow then windows = windows + 1 end
		lastWindow = open
		if open then
			local dist = math.sqrt((r.x-d.me.x)^2+(r.z-d.me.z)^2)
			local w = d.combat:get("IA").weaponId
			if dist <= 4.5 and d.lastIntent and d.lastIntent.action and (d.lastIntent.action == "LightAttack" or d.lastIntent.action == "HeavyAttack") then
				used = used + 1
			end
		end
	end
end
print(string.format("ventanas de recuperación rival: %d (frames %d) | ataques de la IA dentro de esas ventanas a rango: %d",
	windows, rivalRecovery, used))
