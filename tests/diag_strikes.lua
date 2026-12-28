-- Cuenta cada GOLPE una vez: su resultado final, no cada evento de frame.
local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local out = { hitDamage = 0, blockedDamage = 0, dodgedStrikes = 0, parriedStrikes = 0, blockedStrikes = 0, hitStrikes = 0, guardbreakStrikes = 0, whiffs = 0 }
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	d:Run()
	-- agrupar eventos del rival hacia la IA por (tiempo redondeado, acción): un golpe genera varios eventos
	local seen = {}
	for _, e in ipairs(d.eventLog) do
		if e.by == "R" and e.who == "IA" and e.action then
			local key = string.format("%d:%s", math.floor(e.time * 10), e.action)
			if not seen[key] then
				seen[key] = true
				if e.kind == "hit" then out.hitStrikes = out.hitStrikes + 1; out.hitDamage = out.hitDamage + (e.damage or 0) end
				if e.kind == "blocked" then out.blockedStrikes = out.blockedStrikes + 1 end
				if e.kind == "dodged" then out.dodgedStrikes = out.dodgedStrikes + 1 end
				if e.kind == "parried" then out.parriedStrikes = out.parriedStrikes + 1 end
			end
		end
		if e.kind == "guardbreak" and e.who == "IA" then out.guardbreakStrikes = out.guardbreakStrikes + 1 end
	end
end
print(string.format("golpes rivales (únicos por tiempo): conectan %d (daño %.0f) | bloqueados %d | esquivados %d | parados %d | rompen guardia %d",
	out.hitStrikes, out.hitDamage, out.blockedStrikes, out.dodgedStrikes, out.parriedStrikes, out.guardbreakStrikes))
