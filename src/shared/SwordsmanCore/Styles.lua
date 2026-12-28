-- Styles.lua
-- Estilos de combate. Un estilo no es una lista de acciones: es una forma de
-- priorizar. Cambia pesos por clase de acción, distancia preferida, paciencia,
-- ritmo, cuánto se fía de la memoria y cuánto anticipa al rival.

local Styles = {}

-- aggression / patience / unpredictability / strategy: 0..1
-- tempo: segundos mínimos entre presiones sin motivo.
-- reactionMult: multiplicador de la velocidad de decisión.
Styles.Profiles = {
	Agresivo = {
		id = "Agresivo", name = "Espadachín agresivo",
		weights = { attack = 1.45, defend = 0.6, evade = 0.8, move = 0.9, focus = 0.7, ult = 1.2, wait = 0.45 },
		aggression = 0.85, patience = 0.25, unpredictability = 0.12, strategy = 0.3,
		tempo = 0.7, reactionMult = 1.0, memoryWeight = 0.8, desiredBand = "close",
		circle = false,
	},
	Defensivo = {
		id = "Defensivo", name = "Espadachín defensivo",
		weights = { attack = 0.8, defend = 1.4, evade = 1.1, move = 0.8, focus = 0.9, ult = 0.8, wait = 1.2 },
		aggression = 0.3, patience = 0.95, unpredictability = 0.05, strategy = 0.6,
		tempo = 1.8, reactionMult = 1.0, memoryWeight = 1.0, desiredBand = "mid",
		circle = false,
	},
	Equilibrado = {
		id = "Equilibrado", name = "Espadachín equilibrado",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.0, focus = 1.0, ult = 1.0, wait = 1.0 },
		aggression = 0.5, patience = 0.6, unpredictability = 0.08, strategy = 0.5,
		tempo = 1.1, reactionMult = 1.0, memoryWeight = 1.0, desiredBand = "mid",
		circle = false,
	},
	Veloz = {
		id = "Veloz", name = "Espadachín veloz",
		weights = { attack = 1.1, defend = 0.8, evade = 1.3, move = 1.3, focus = 1.0, ult = 0.9, wait = 0.4 },
		aggression = 0.65, patience = 0.25, unpredictability = 0.12, strategy = 0.3,
		tempo = 0.5, reactionMult = 1.4, memoryWeight = 0.8, desiredBand = "close",
		circle = true,
	},
	Estrategico = {
		id = "Estrategico", name = "Espadachín estratégico",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.0, focus = 1.2, ult = 1.1, wait = 1.1 },
		aggression = 0.5, patience = 1.0, unpredictability = 0.03, strategy = 1.0,
		tempo = 1.4, reactionMult = 1.0, memoryWeight = 1.6, desiredBand = "mid",
		circle = true,
	},
	Contraataque = {
		id = "Contraataque", name = "Maestro de contraataques",
		weights = { attack = 0.7, defend = 1.2, evade = 1.3, move = 0.9, focus = 0.9, ult = 0.9, wait = 1.3 },
		aggression = 0.35, patience = 1.2, unpredictability = 0.05, strategy = 0.7,
		tempo = 1.6, reactionMult = 1.1, memoryWeight = 1.1, desiredBand = "mid",
		circle = false,
	},
	Impredecible = {
		id = "Impredecible", name = "Estilo impredecible",
		weights = { attack = 1.0, defend = 1.0, evade = 1.0, move = 1.1, focus = 1.0, ult = 1.0, wait = 0.7 },
		aggression = 0.5, patience = 0.4, unpredictability = 1.0, strategy = 0.2,
		tempo = 0.9, reactionMult = 1.0, memoryWeight = 0.5, desiredBand = "mid",
		circle = true,
	},
}

Styles.Order = { "Agresivo", "Defensivo", "Equilibrado", "Veloz", "Estrategico", "Contraataque", "Impredecible" }

function Styles.Get(id)
	return Styles.Profiles[id] or Styles.Profiles.Equilibrado
end

-- Combina un estilo con los ajustes del panel (agresividad y estrategia van de 0 a 1).
-- Con el valor por defecto (0.5) no cambia nada; por encima o por debajo lo empuja.
function Styles.Tuned(id, aggression, strategy)
	local base = Styles.Get(id)
	local t = {}
	for k, v in pairs(base) do t[k] = v end
	t.weights = {}
	for k, v in pairs(base.weights) do t.weights[k] = v end
	local ag = (aggression or 0.5) - 0.5
	t.weights.attack = t.weights.attack * (1 + ag * 0.8)
	t.weights.defend = t.weights.defend * (1 - ag * 0.6)
	t.aggression = math.max(0, math.min(1, base.aggression + ag))
	t.patience = math.max(0, math.min(1, base.patience - ag * 0.5))
	local sg = (strategy or 0.5) - 0.5
	t.strategy = math.max(0, math.min(1, base.strategy + sg))
	t.memoryWeight = base.memoryWeight * (1 + sg * 0.6)
	return t
end

return Styles
