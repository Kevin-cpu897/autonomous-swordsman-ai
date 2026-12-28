local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local margins, rivalHitsTotal, idleBefore = {}, 0, 0
local defOK, defLate, defNone = 0, 0, 0
for seed = 1, 4 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	local windupStart = nil
	local lastDef = nil
	while not d.ended and d.elapsed < 40 do
		d:Step()
		local r = d.rival
		if r.action == "LightAttack" and r.phase == "windup" and not windupStart then
			windupStart = d.elapsed
			lastDef = nil
		end
		if d.lastIntent and (d.lastIntent.action == "Dodge" or d.lastIntent.action == "Block" or d.lastIntent.action == "Sidestep") then
			lastDef = d.elapsed
		end
		if r.phase ~= "windup" and r.phase ~= "active" then
			if windupStart then
				-- fin del golpe: ¿hubo defensa en la ventana?
				local ok = lastDef and lastDef >= windupStart
				if ok then defOK = defOK + 1 else defNone = defNone + 1 end
				windupStart = nil
			end
		end
	end
	for _, e in ipairs(d.eventLog) do
		if e.kind == "hit" and e.who == "IA" then rivalHitsTotal = rivalHitsTotal + 1 end
	end
end
print(string.format("golpes del rival: con defensa en su ventana %d, sin defensa %d | golpes que aun así conectaron %d", defOK, defNone, rivalHitsTotal))
