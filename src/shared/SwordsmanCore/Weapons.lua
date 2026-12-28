-- Weapons.lua
-- Catálogo de armas propias del proyecto. Cada arma define sus números y
-- tres cosas que la IA usa para decidir: ventajas, debilidades y un "perfil"
-- de combate (qué le conviene hacer con ella).
--
-- Unidades: reach en studs, speed = multiplicador de velocidad de ataque (1 = normal),
-- damage = daño base del golpe ligero, poise = cuánto aguanta sin trabarse (0..1),
-- guardBreak = capacidad de romper guardias (0..1), handling = maniobrabilidad (0..1).

local Weapons = {}

Weapons.Catalog = {
	Espada = {
		id = "Espada", name = "Espada larga",
		reach = 6.0, speed = 1.0, damage = 8, poise = 0.5, guardBreak = 0.4, handling = 0.75,
		heavyMult = 1.2, comboMax = 4, parryBonus = 0.15, dodgeBonus = 0.0,
		strengths = { "balance", "combos", "parada" },
		weaknesses = { "alcance corto frente a lanzas", "lenta contra dagas" },
		profile = { preferredRange = 4.5, aggression = 0.5, playsDefense = 0.5, prefersCombo = true },
	},
	Guadana = {
		id = "Guadana", name = "Guadaña",
		reach = 7.5, speed = 0.8, damage = 11, poise = 0.7, guardBreak = 0.75, handling = 0.45,
		heavyMult = 1.35, comboMax = 2, parryBonus = 0.0, dodgeBonus = -0.05,
		strengths = { "alcance largo", "golpes de barrido", "romper guardias" },
		weaknesses = { "lenta al girar", "vulnerable si la rodean" },
		profile = { preferredRange = 6.0, aggression = 0.6, playsDefense = 0.3, prefersCombo = false },
	},
	Lanza = {
		id = "Lanza", name = "Lanza",
		reach = 9.0, speed = 1.1, damage = 7, poise = 0.4, guardBreak = 0.3, handling = 0.6,
		heavyMult = 1.1, comboMax = 3, parryBonus = 0.05, dodgeBonus = 0.05,
		strengths = { "máximo alcance", "estocadas seguidas", "mantener distancia" },
		weaknesses = { "poco daño de cerca", "difícil de manejar en espacios cerrados" },
		profile = { preferredRange = 7.0, aggression = 0.55, playsDefense = 0.35, prefersCombo = true },
	},
	Hacha = {
		id = "Hacha", name = "Hacha",
		reach = 5.0, speed = 0.7, damage = 13, poise = 0.8, guardBreak = 0.9, handling = 0.4,
		heavyMult = 1.5, comboMax = 2, parryBonus = -0.05, dodgeBonus = -0.05,
		strengths = { "daño alto", "romper guardias", "aguanta golpes" },
		weaknesses = { "muy lenta", "fallos caros" },
		profile = { preferredRange = 4.0, aggression = 0.7, playsDefense = 0.25, prefersCombo = false },
	},
	Daga = {
		id = "Daga", name = "Daga",
		reach = 3.0, speed = 1.5, damage = 5, poise = 0.2, guardBreak = 0.1, handling = 1.0,
		heavyMult = 1.0, comboMax = 4, parryBonus = 0.1, dodgeBonus = 0.15,
		strengths = { "muy rápida", "combos largos", "esquivas cortas" },
		weaknesses = { "poco alcance", "cae con un golpe fuerte" },
		profile = { preferredRange = 2.5, aggression = 0.7, playsDefense = 0.4, prefersCombo = true },
	},
	ArmasDobles = {
		id = "ArmasDobles", name = "Armas dobles",
		reach = 4.5, speed = 1.3, damage = 6, poise = 0.35, guardBreak = 0.2, handling = 0.8,
		heavyMult = 1.15, comboMax = 4, parryBonus = -0.05, dodgeBonus = 0.1,
		strengths = { "presión continua", "combos cortos y rápidos" },
		weaknesses = { "poca defensa", "cansan rápido" },
		profile = { preferredRange = 3.5, aggression = 0.85, playsDefense = 0.2, prefersCombo = true },
	},
	Mandoble = {
		id = "Mandoble", name = "Mandoble",
		reach = 6.5, speed = 0.85, damage = 12, poise = 0.65, guardBreak = 0.7, handling = 0.5,
		heavyMult = 1.3, comboMax = 2, parryBonus = -0.05, dodgeBonus = -0.02,
		strengths = { "daño sostenido", "rompe guardias" },
		weaknesses = { "lento de reacción", "se abre tras golpear" },
		profile = { preferredRange = 5.5, aggression = 0.6, playsDefense = 0.3, prefersCombo = false },
	},
}

Weapons.Order = { "Espada", "Guadana", "Lanza", "Hacha", "Daga", "ArmasDobles", "Mandoble" }

function Weapons.Get(id)
	return Weapons.Catalog[id] or Weapons.Catalog.Espada
end

-- Ventaja relativa de un arma frente a otra: reach, velocidad y poise.
-- Devuelve número -1..1 (positivo = a favor de `mine`).
function Weapons.Matchup(mine, theirs)
	local a, b = Weapons.Get(mine), Weapons.Get(theirs)
	local reachEdge = math.max(-1, math.min(1, (a.reach - b.reach) / 4))
	local speedEdge = math.max(-1, math.min(1, (a.speed - b.speed) / 1.0))
	local poiseEdge = math.max(-1, math.min(1, (a.poise - b.poise) / 0.6))
	local guardEdge = math.max(-1, math.min(1, (a.guardBreak - b.poise) / 0.8))
	return math.max(-1, math.min(1, 0.35 * reachEdge + 0.3 * speedEdge + 0.2 * poiseEdge + 0.15 * guardEdge))
end

return Weapons
