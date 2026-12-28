local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local Config = RT.require(RT.core.Config)
local gb, lowStam, samples = 0, 0, {}
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	while not d.ended and d.elapsed < 40 do
		d:Step()
		for _, e in ipairs(d.eventLog) do
			if e.kind == "guardbreak" and e.who == "IA" then
				gb = gb + 1
				if #samples < 6 then samples[#samples+1] = string.format("%.0f", d.me.stamina) end
			end
		end
	end
end
print("rupturas de guardia:", gb, " energía IA al romperse (muestra):", table.concat(samples, " "))
print(string.format("costo de bloqueo por punto de daño: %.2f | drenaje por golpe bloqueado LightAttack=%.1f", Config.Combat.blockDrain, 8 * (1 - Config.Actions.Block.reduction) * Config.Combat.blockDrain))
