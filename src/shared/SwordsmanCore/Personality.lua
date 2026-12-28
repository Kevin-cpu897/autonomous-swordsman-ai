-- Personality.lua
-- Temperamento del espadachín. A diferencia del estilo (cómo lucha), la
-- personalidad es cómo siente el combate: su disciplina, orgullo, cautela
-- y curiosidad modifican las decisiones y el tono de sus comentarios.

local Personality = {}

Personality.Profiles = {
	Disciplinado = {
		id = "Disciplinado", name = "Disciplinado",
		discipline = 1.0, -- reduce ruido y errores, favorece esperar
		classMult = {}, heavyMult = 1.0, ultMult = 1.0, lockMult = 1.0,
		repeatMult = 1.3, noiseMult = 0.6, mistakeMult = 0.6,
		waitBonus = 0.4, reserveAdd = 0, varietyBonus = 0,
		tone = "Paciencia. Cada golpe tiene que ganarse.",
	},
	Orgulloso = {
		id = "Orgulloso", name = "Orgulloso",
		discipline = 0.4,
		classMult = { attack = 1.15 }, heavyMult = 1.3, ultMult = 1.2, lockMult = 0.7,
		repeatMult = 0.9, noiseMult = 1.0, mistakeMult = 1.2,
		waitBonus = -0.2, reserveAdd = -4, varietyBonus = 0,
		tone = "Mi espada no se detiene ante nadie.",
	},
	Cauteloso = {
		id = "Cauteloso", name = "Cauteloso",
		discipline = 0.7,
		classMult = { attack = 0.85, defend = 1.2, evade = 1.2 }, heavyMult = 0.7, ultMult = 0.8, lockMult = 1.2,
		repeatMult = 1.1, noiseMult = 0.8, mistakeMult = 0.8,
		waitBonus = 0.3, reserveAdd = 6, varietyBonus = 0,
		tone = "Primero sobrevivir, luego ganar.",
	},
	Curioso = {
		id = "Curioso", name = "Curioso",
		discipline = 0.3,
		classMult = {}, heavyMult = 1.0, ultMult = 1.0, lockMult = 1.0,
		repeatMult = 0.6, noiseMult = 1.3, mistakeMult = 1.1,
		waitBonus = -0.1, reserveAdd = 0, varietyBonus = 0.8,
		tone = "Quiero ver qué pasa si pruebo otra cosa.",
	},
}

Personality.Order = { "Disciplinado", "Orgulloso", "Cauteloso", "Curioso" }

function Personality.Get(id)
	return Personality.Profiles[id] or Personality.Profiles.Disciplinado
end

return Personality
