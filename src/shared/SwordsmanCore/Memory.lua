-- Memory.lua
-- Memoria del espadachín: lo que aprendió de combates anteriores.
--  * Resultados por acción (media móvil exponencial): qué le funciona.
--  * Patrones enemigos: qué ataca cada enemigo y en qué situación.
--  * Errores: decisiones que terminaron mal, para analizarlas luego.
--  * Preferencias: acciones y rangos que el espadachín ha ido favoreciendo.
--  * Estadísticas de combate.
--
-- Pura y serializable (Memory.Serialize / Memory.Deserialize). El guardado
-- real (DataStore) lo hace la capa de servidor, nunca el cliente.

local Config = require(script.Parent.Config)

local Memory = {}
Memory.__index = Memory

local ALPHA = Config.Learning.emaAlpha

local function newActionStat()
	return { uses = 0, score = 0.5, hits = 0, whiffs = 0, dodged = 0 }
end

function Memory.new(data)
	local self = setmetatable({}, Memory)
	data = data or {}
	self.actions = data.actions or {}          -- [actionName] = stat
	self.enemies = data.enemies or {}          -- [enemyId] = { attacks = { {kind, ctx, t} }, kindCounts = {light=n,...}, lastStyle }
	self.mistakes = data.mistakes or {}        -- lista de errores
	self.preferences = data.preferences or {}  -- [actionName] = número de veces que la eligió con ventaja
	self.stats = data.stats or {
		fights = 0, wins = 0, losses = 0, damageDealt = 0, damageTaken = 0,
		dodges = 0, blocks = 0, counters = 0, perfectDodges = 0,
	}
	self.history = data.history or {}          -- últimas decisiones (monotonía)
	self.lessons = data.lessons or {}          -- resúmenes cortos de lo aprendido
	return self
end

function Memory:stat(action)
	local s = self.actions[action]
	if not s then
		s = newActionStat()
		self.actions[action] = s
	end
	return s
end

-- Registra el resultado de una acción. outcome: "hit" | "whiff" | "dodged" | "neutral" | "good" | "bad"
-- value: -1..1 (qué tan bien salió).
function Memory:recordOutcome(action, outcome, value)
	local s = self:stat(action)
	s.uses = s.uses + 1
	if outcome == "hit" then s.hits = s.hits + 1
	elseif outcome == "whiff" then s.whiffs = s.whiffs + 1
	elseif outcome == "dodged" then s.dodged = s.dodged + 1 end
	value = math.max(-1, math.min(1, value or 0))
	local normalized = (value + 1) / 2 -- 0..1
	s.score = s.score * (1 - ALPHA) + normalized * ALPHA
	return s
end

-- Registra un ataque observado de un enemigo para reconocer patrones.
-- ctx = { range = "close"|"mid"|"far", hpBand = "high"|"mid"|"low" }
function Memory:recordEnemyAttack(enemyId, kind, ctx)
	local e = self.enemies[enemyId]
	if not e then
		e = { attacks = {}, kindCounts = {}, total = 0 }
		self.enemies[enemyId] = e
	end
	e.kindCounts[kind] = (e.kindCounts[kind] or 0) + 1
	e.total = e.total + 1
	table.insert(e.attacks, { kind = kind, range = ctx and ctx.range, hpBand = ctx and ctx.hpBand })
	while #e.attacks > Config.Learning.maxEnemyAttacks do
		table.remove(e.attacks, 1)
	end
end

-- Probabilidad estimada de que el enemigo use `kind` (suavizada con prior uniforme).
function Memory:predictEnemy(enemyId, kind, ctx)
	local e = self.enemies[enemyId]
	if not e or e.total == 0 then return 0.25 end
	local count = 0
	local considered = 0
	for _, a in ipairs(e.attacks) do
		local matchCtx = (not ctx) or (a.range == ctx.range)
		if matchCtx then
			considered = considered + 1
			if a.kind == kind then count = count + 1 end
		end
	end
	if considered < 3 then
		-- Pocos datos en este contexto: usar el total.
		return (e.kindCounts[kind] or 0) / e.total
	end
	return (count + 0.5) / (considered + 2)
end

-- Qué tan "predecible" es un enemigo: 0 = al azar, 1 = siempre el mismo golpe.
function Memory:enemyPredictability(enemyId)
	local e = self.enemies[enemyId]
	if not e or e.total < 5 then return 0 end
	local maxCount = 0
	for _, c in pairs(e.kindCounts) do
		if c > maxCount then maxCount = c end
	end
	return maxCount / e.total
end

function Memory:recordMistake(entry)
	table.insert(self.mistakes, entry)
	while #self.mistakes > Config.Learning.maxMistakes do
		table.remove(self.mistakes, 1)
	end
end

function Memory:recordPreference(action)
	self.preferences[action] = (self.preferences[action] or 0) + 1
end

function Memory:pushHistory(action)
	table.insert(self.history, action)
	while #self.history > Config.Learning.historyLength do
		table.remove(self.history, 1)
	end
end

-- Cuántas veces seguidas (al final del historial) se ha usado la misma acción.
function Memory:streakOf(action)
	local n = 0
	for i = #self.history, 1, -1 do
		if self.history[i] == action then n = n + 1 else break end
	end
	return n
end

-- Frecuencia de una acción en el historial reciente (0..1).
function Memory:recentShare(action)
	if #self.history == 0 then return 0 end
	local n = 0
	for _, a in ipairs(self.history) do
		if a == action then n = n + 1 end
	end
	return n / #self.history
end

function Memory:addLesson(text)
	table.insert(self.lessons, text)
	while #self.lessons > 20 do table.remove(self.lessons, 1) end
end

-- Cierra un combate y actualiza estadísticas y lecciones.
function Memory:endFight(summary)
	local st = self.stats
	st.fights = st.fights + 1
	if summary.won then st.wins = st.wins + 1 else st.losses = st.losses + 1 end
	st.damageDealt = st.damageDealt + (summary.damageDealt or 0)
	st.damageTaken = st.damageTaken + (summary.damageTaken or 0)
	st.dodges = st.dodges + (summary.dodges or 0)
	st.blocks = st.blocks + (summary.blocks or 0)
	st.counters = st.counters + (summary.counters or 0)
	st.perfectDodges = st.perfectDodges + (summary.perfectDodges or 0)

	if not summary.won and summary.topMistake then
		self:addLesson(summary.topMistake)
	elseif summary.won and summary.bestAction then
		self:addLesson("Funcionó: " .. summary.bestAction)
	end
	self.history = {}
end

function Memory:winRate()
	if self.stats.fights == 0 then return 0.5 end
	return self.stats.wins / self.stats.fights
end

-- Serialización a tabla plana (sólo tipos JSON-compatibles).
function Memory:Serialize()
	return {
		actions = self.actions,
		enemies = self.enemies,
		mistakes = self.mistakes,
		preferences = self.preferences,
		stats = self.stats,
		lessons = self.lessons,
		-- history no se guarda: es de combate en curso.
	}
end

function Memory.Deserialize(data)
	return Memory.new(data)
end

return Memory
