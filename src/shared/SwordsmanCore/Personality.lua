-- Personality.lua
-- Temperamento del espadachín: cómo siente el combate. Modula el estilo,
-- el tono de sus comentarios y pequeñas inclinaciones de decisión.

local Personality = {}

Personality.Profiles = {
	Disciplinado = {
		id = "Disciplinado", name = "Disciplinado",
		discipline = 1.0, noiseMult = 0.6, mistakeMult = 0.6, repeatMult = 1.3,
		waitBonus = 0.4, reserveAdd = 0, varietyBonus = 0, heavyMult = 1.0, ultMult = 1.0,
		classMult = {},
		tone = "Paciencia. Cada golpe tiene que ganarse.",
		traits = { "paciente", "metódico" },
	},
	Orgulloso = {
		id = "Orgulloso", name = "Orgulloso",
		discipline = 0.4, noiseMult = 1.0, mistakeMult = 1.2, repeatMult = 0.9,
		waitBonus = -0.2, reserveAdd = -4, varietyBonus = 0, heavyMult = 1.3, ultMult = 1.2,
		classMult = { attack = 1.15 },
		tone = "Mi espada no se detiene ante nadie.",
		traits = { "ambicioso", "frontal" },
	},
	Cauteloso = {
		id = "Cauteloso", name = "Cauteloso",
		discipline = 0.7, noiseMult = 0.8, mistakeMult = 0.8, repeatMult = 1.1,
		waitBonus = 0.3, reserveAdd = 6, varietyBonus = 0, heavyMult = 0.7, ultMult = 0.8,
		classMult = { attack = 0.85, defend = 1.2, evade = 1.2 },
		tone = "Primero sobrevivir, luego ganar.",
		traits = { "prudente", "observador" },
	},
	Curioso = {
		id = "Curioso", name = "Curioso",
		discipline = 0.3, noiseMult = 1.3, mistakeMult = 1.1, repeatMult = 0.6,
		waitBonus = -0.1, reserveAdd = 0, varietyBonus = 0.8, heavyMult = 1.0, ultMult = 1.0,
		classMult = {},
		tone = "Quiero ver qué pasa si pruebo otra cosa.",
		traits = { "experimental", "inquieto" },
	},
}

Personality.Order = { "Disciplinado", "Orgulloso", "Cauteloso", "Curioso" }

function Personality.Get(id)
	return Personality.Profiles[id] or Personality.Profiles.Disciplinado
end

return Personality
