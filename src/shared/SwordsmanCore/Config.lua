-- Config.lua
-- Acciones de combate disponibles y parámetros base.
-- Esta tabla describe QUÉ puede hacer el espadachín. Cómo se ejecuta cada
-- acción en tu juego se define aparte, en ActionAdapter (capa de servidor).

local Config = {}

-- Clases de acción:
--   attack  : golpes ofensivos
--   defend  : bloqueos
--   evade   : esquivas
--   move    : movimiento (salto)
--   focus   : seleccionar/bloquear objetivo
--   ult     : movimiento definitivo
--   wait    : no hacer nada a propósito (paciencia)
Config.Actions = {
	LightAttack = { key = "M1",    class = "attack", cost = 6,  cooldown = 0.55, startup = 0.12, reach = 7 },
	HeavyAttack = { key = "M2",    class = "attack", cost = 16, cooldown = 1.5,  startup = 0.45, reach = 8 },
	Block       = { key = "F",     class = "defend", cost = 0,  cooldown = 0.25, duration = 0.9 },
	Dodge       = { key = "Q",     class = "evade",  cost = 14, cooldown = 0.9,  duration = 0.35 },
	Sidestep    = { key = "Shift", class = "evade",  cost = 12, cooldown = 0.9,  duration = 0.3 },
	LockOn      = { key = "T",     class = "focus",  cost = 0,  cooldown = 1.0,  duration = 0.1 },
	Jump        = { key = "Space", class = "move",   cost = 8,  cooldown = 1.2,  duration = 0.5 },
	Ultimate    = { key = "R",     class = "ult",    cost = 60, cooldown = 25,   startup = 0.6, reach = 10 },
	Wait        = { key = nil,     class = "wait",   cost = 0,  cooldown = 0,    duration = 0.4 },
}

-- Acciones que usan el teclado/ratón real (las que pasan por ActionAdapter).
Config.InputActions = {
	"LightAttack", "HeavyAttack", "Block", "Dodge", "Sidestep", "LockOn", "Jump", "Ultimate",
}

-- Dificultad: controla qué tan rápido reacciona, cuánto ruido hay y cada cuánto decide.
Config.Difficulty = {
	Facil     = { reactionTime = 0.55, decisionInterval = 0.45, noise = 0.35, mistakeChance = 0.18 },
	Normal    = { reactionTime = 0.35, decisionInterval = 0.30, noise = 0.18, mistakeChance = 0.08 },
	Dificil   = { reactionTime = 0.22, decisionInterval = 0.20, noise = 0.08, mistakeChance = 0.03 },
	Pesadilla = { reactionTime = 0.12, decisionInterval = 0.12, noise = 0.03, mistakeChance = 0.01 },
}

-- Parámetros de memoria / aprendizaje.
Config.Learning = {
	emaAlpha = 0.15,          -- qué tanto pesa un resultado nuevo frente al histórico
	memoryWeight = 0.9,       -- cuánto influye el historial en la decisión
	repeatPenalty = 0.35,     -- penalización por repetir la misma acción muchas veces seguidas
	historyLength = 12,       -- decisiones recientes que se tienen en cuenta para la monotonía
	maxMistakes = 60,         -- errores guardados para análisis
	maxEnemyAttacks = 40,     -- ataques enemigos recordados por enemigo (patrones)
}

-- Tiempos de referencia del combate (segundos).
Config.Timing = {
	dodgeWindowMin = 0.08,    -- ventana mínima para esquivar un ataque entrante
	dodgeWindowMax = 0.45,    -- ventana máxima útil
	blockWindowMax = 1.2,     -- a partir de aquí conviene bloquear en vez de esquivar
	punishWindow = 0.9,       -- tiempo que tiene el enemigo de recuperación para castigarlo
}

return Config
