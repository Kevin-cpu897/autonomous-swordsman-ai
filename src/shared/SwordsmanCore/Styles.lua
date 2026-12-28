-- Styles.lua
-- Estilos de combate. Cada estilo cambia PESOS de decisión, distancia preferida,
-- paciencia, cuánto usa la memoria y cuánto ruido introduce.
-- Un estilo no es una lista de acciones: es una forma de priorizar.

local Styles = {}

-- weights: multiplicadores por clase de acción (1 = neutral).
-- lightBias / heavyBias / counterBias / ultBias: sesgos por acción concreta.
-- desiredRange: distancia (studs) a la que prefiere combatir.
-- reserve: energía mínima que intenta conservar.
-- patience: 0..1, cuánto le cuesta actuar sin motivo claro.
-- unpredictability: 0..1, cuánta variación aleatoria introduce.
-- reactionMult: multiplicador de velocidad de decisión (>1 = más rápido).
-- circle: si rodea al enemigo en vez de quedarse quieto.
-- memoryWeight: cuánto se fía de lo aprendido.
-- strategy: 0..1, peso de la predicción de patrones enemigos.
-- tempo: segundos mínimos entre ataques sin motivo (presión). Limita el ritmo.

Styles.Profiles = {
	Agresivo = {
		id = "Agresivo", name = "Espadachín agresivo",
		weights = { attack = 1.45, defend = 0.6, evade = 0.8, move = 0.9, focus = 0.7, ult = 1.2, wait = 0.45 },
		lightBias = 1.1, heavyBias = 1.0, counterBias = 1.0, ultBias = 1.0,
		desiredRange = 3.5, reserve = 8, patience = 0.3, unpredictability = 0.15,
		reactionMult = 1.0, circle = false, memoryWeight = 0.8, strategy = 0.3, tempo = 0.7,
	},
	Defensivo = {
		id = "Defensivo", name = "Espadachín defensivo",
		weights = { attack = 0.8, defend = 1.4, evade = 1.1, move = 0.8, focus = 0.9, ult = 0.8, wait = 1.2 },
		lightBias = 0.9, heavyBias = 0.6, counterBias = 1.4, ultBias = 0.7,
		desiredRange = 6, reserve = 20, patience = 1.0, unpredictability = 0.05,
		reactionMult = 1.0, circle = false, memoryWeight = 1.0, strategy = 0.6, tempo = 1.8,
	},
	Equilibrado = {
		id = "Equilibrado", name = "Espadachín equilibrado",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.0, focus = 1.0, ult = 1.0, wait = 1.0 },
		lightBias = 1.0, heavyBias = 1.0, counterBias = 1.0, ultBias = 1.0,
		desiredRange = 5, reserve = 14, patience = 0.6, unpredictability = 0.08,
		reactionMult = 1.0, circle = false, memoryWeight = 1.0, strategy = 0.5, tempo = 1.1,
	},
	Veloz = {
		id = "Veloz", name = "Espadachín veloz",
		weights = { attack = 1.1, defend = 0.8, evade = 1.3, move = 1.3, focus = 1.0, ult = 0.9, wait = 0.4 },
		lightBias = 1.5, heavyBias = 0.3, counterBias = 1.0, ultBias = 0.9,
		desiredRange = 4.5, reserve = 10, patience = 0.25, unpredictability = 0.12,
		reactionMult = 1.4, circle = true, memoryWeight = 0.8, strategy = 0.3, tempo = 0.5,
	},
	Estrategico = {
		id = "Estrategico", name = "Espadachín estratégico",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.0, focus = 1.2, ult = 1.1, wait = 1.1 },
		lightBias = 1.0, heavyBias = 1.1, counterBias = 1.1, ultBias = 1.0,
		desiredRange = 5.5, reserve = 16, patience = 1.0, unpredictability = 0.03,
		reactionMult = 1.0, circle = true, memoryWeight = 1.6, strategy = 1.0, tempo = 1.4,
	},
	Contraataque = {
		id = "Contraataque", name = "Maestro de contraataques",
		weights = { attack = 0.7, defend = 1.2, evade = 1.3, move = 0.9, focus = 0.9, ult = 0.9, wait = 1.3 },
		lightBias = 1.2, heavyBias = 1.2, counterBias = 2.0, ultBias = 0.9,
		desiredRange = 5, reserve = 14, patience = 1.2, unpredictability = 0.05,
		reactionMult = 1.1, circle = false, memoryWeight = 1.1, strategy = 0.7, tempo = 1.6,
	},
	Impredecible = {
		id = "Impredecible", name = "Estilo impredecible",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.1, focus = 1.0, ult = 1.0, wait = 0.7 },
		lightBias = 1.0, heavyBias = 1.0, counterBias = 1.0, ultBias = 1.0,
		desiredRange = 4.5, reserve = 10, patience = 0.4, unpredictability = 1.0,
		reactionMult = 1.0, circle = true, memoryWeight = 0.5, strategy = 0.2, tempo = 0.9,
	},
}

Styles.Order = { "Agresivo", "Defensivo", "Equilibrado", "Veloz", "Estrategico", "Contraataque", "Impredecible" }

function Styles.Get(id)
	return Styles.Profiles[id] or Styles.Profiles.Equilibrado
end

return Styles
