-- Config.lua
-- Parámetros del motor de combate propio y de la IA.
-- Todo lo que aquí aparece lo define el propio proyecto: no es una lista de
-- controles de Guadaña ni de ningún otro juego.

local Config = {}

-- Motor de combate ------------------------------------------------------------
Config.Combat = {
	maxHp = 100,
	maxStamina = 100,
	staminaRegen = 14,          -- por segundo en reposo
	staminaRegenBusy = 6,       -- atacando o recuperándose
	staminaRegenBlock = 4,      -- bloqueando
	blockDrain = 2.2,           -- energía que cuesta absorber un punto de daño bloqueado
	arenaHalf = 28,             -- la arena va de -28 a 28 en X y en Z
	bodyRadius = 0.9,           -- radio de cuerpo: no se solapan dos luchadores
	turnRate = 5.5,             -- rad/s al girar hacia el rival
	lockTurnRate = 9,           -- con T (fijar objetivo)
	busyTurnFactor = 0.25,      -- girar casi no se puede durante un ataque
	hitstunLight = 0.2,
	hitstunHeavy = 0.35,
	parryStun = 0.45,           -- el atacante al que paran queda aturdido
	parryCounterWindow = 0.7,   -- tiempo para contraatacar tras una parada
	guardBreakStun = 0.9,
	counterDamageMult = 1.25,
	ultMax = 100,
	ultFromDamageDealt = 0.5,
	ultFromDamageTaken = 0.3,
	roundTime = 60,
	roundResetDelay = 2.0,
}

-- Acciones de combate (las 8 teclas + Wait) --------------------------------------
-- windup = preparación, active = ventana en la que el golpe puede conectar,
-- recovery = tiempo de recuperación tras el golpe.
Config.Actions = {
	LightAttack = { key = "M1",    class = "attack", cost = 6,  cooldown = 0,    windup = 0.14, active = 0.10, recovery = 0.22, damage = 8 },
	HeavyAttack = { key = "M2",    class = "attack", cost = 16, cooldown = 1.2,  windup = 0.42, active = 0.14, recovery = 0.45, damage = 18, guardBreak = 0.5 },
	Block       = { key = "F",     class = "defend", cost = 0,  cooldown = 0.2,  duration = 1.0, reduction = 0.6 },
	Dodge       = { key = "Q",     class = "evade",  cost = 14, cooldown = 0.8,  duration = 0.32, iframes = 0.30, distance = 3.5 },
	Sidestep    = { key = "Shift", class = "evade",  cost = 10, cooldown = 0.7,  duration = 0.28, iframes = 0.25, distance = 2.5 },
	LockOn      = { key = "T",     class = "focus",  cost = 0,  cooldown = 0.6,  duration = 3.0 },
	Jump        = { key = "Space", class = "move",   cost = 8,  cooldown = 1.0,  duration = 0.55, iframes = 0.40, height = 3 },
	Ultimate    = { key = "R",     class = "ult",    cost = 0,  cooldown = 15,   windup = 0.6, active = 0.2, recovery = 0.8, damage = 40, reachMult = 1.3, guardBreak = 1.0 },
	Wait        = { key = nil,     class = "wait",   cost = 0,  cooldown = 0,    duration = 0.4 },
}

-- Acciones de movimiento (no son teclas del juego; la capa de Roblox las traduce a
-- desplazamiento). En modo manual se pueden enviar con W/S/A/D.
Config.Movement = {
	Advance = { speed = 5.5 },
	Retreat = { speed = 4.5 },
	Circle  = { speed = 4.2 },
	Hold    = { speed = 0 },
}

-- Combos: ventana para encadenar golpes ligeros y multiplicador de daño por paso.
Config.Combo = {
	window = 0.55,
	multipliers = { 1.0, 1.12, 1.28, 1.45 },
}

-- Percepción ----------------------------------------------------------------------
Config.Timing = {
	dodgeWindowMin = 0.05,      -- ventana mínima para esquivar un golpe entrante
	dodgeWindowMax = 0.45,      -- ventana máxima útil
	blockWindowMax = 1.2,       -- desde aquí conviene bloquear
}

-- Dificultad: latencia de reacción, cadencia de decisión, ruido y errores.
Config.Difficulty = {
	Facil     = { reactionTime = 0.55, decisionInterval = 0.45, noise = 0.35, mistakeChance = 0.18 },
	Normal    = { reactionTime = 0.35, decisionInterval = 0.30, noise = 0.18, mistakeChance = 0.08 },
	Dificil   = { reactionTime = 0.22, decisionInterval = 0.20, noise = 0.08, mistakeChance = 0.03 },
	Pesadilla = { reactionTime = 0.12, decisionInterval = 0.12, noise = 0.03, mistakeChance = 0.01 },
}

-- Aprendizaje ----------------------------------------------------------------------
Config.Learning = {
	emaAlpha = 0.15,            -- peso de un resultado nuevo frente al histórico (acciones)
	matchupAlpha = 0.12,        -- peso de un resultado nuevo (matchups de armas)
	memoryWeight = 0.9,
	repeatPenalty = 0.35,
	historyLength = 12,
	maxMistakes = 60,
	maxLessons = 20,
}

-- Ajustes del panel, con límites ------------------------------------------------------
Config.Settings = {
	reactionSpeed = { min = 0.5, max = 2.0, default = 1.0 },
	aggression    = { min = 0.0, max = 1.0, default = 0.5 },
	strategy      = { min = 0.0, max = 1.0, default = 0.5 },
}

Config.InputActions = { "LightAttack", "HeavyAttack", "Block", "Dodge", "Sidestep", "LockOn", "Jump", "Ultimate" }

return Config
