-- Memory.lua
-- Memoria del espadachín, persistente y acotada en tamaño.
--
--  * actions[name]     : media móvil del resultado de cada acción + contadores.
--  * weapons[id]       : estadísticas por arma propia (éxito en golpes, esquivas, paradas).
--  * matchups[key]     : resultado por par "miArma>armaRival" (aprendido, no fijo).
--  * rivals[id]        : patrones del rival: cuántas veces usó cada acción y en qué
--                        contexto (distancia, vida). Se conservan sólo los últimos N.
--  * mistakes          : últimos errores con su causa, para analizarlos.
--  * lessons           : frases breves de lo aprendido.
--  * stats             : contadores de combates.
--
-- Optimización: los datos por rival se acotan (maxRivalSamples), los errores y
-- lecciones tienen tope, y Serialize() devuelve sólo tablas JSON-compatibles
-- con claves cortas. Así cabe en DataStore sin crecer sin límite.

local Config = require(script.Parent.Config)

local Memory = {}
Memory.__index = Memory

local ALPHA = Config.Learning.emaAlpha
local MATCHUP_ALPHA = Config.Learning.matchupAlpha
local MAX_RIVAL_SAMPLES = 60
local MAX_MISTAKES = Config.Learning.maxMistakes
local MAX_LESSONS = Config.Learning.maxLessons
local VERSION = 2

local function freshStat()
	return { uses = 0, score = 0.5, hits = 0, whiffs = 0, parried = 0, dodged = 0, blocked = 0 }
end

function Memory.new(data)
	local self = setmetatable({}, Memory)
	data = data or {}
	self.actions = data.actions or {}
	self.weapons = data.weapons or {}
	self.matchups = data.matchups or {}
	self.rivals = data.rivals or {}
	self.mistakes = data.mistakes or {}
	self.lessons = data.lessons or {}
	self.stats = data.stats or { fights = 0, wins = 0, losses = 0, damageDealt = 0, damageTaken = 0 }
	self.history = {}      -- acciones recientes (no se guarda)
	self.recentDefense = {}
	return self
end

function Memory:stat(name)
	local s = self.actions[name]
	if not s then s = freshStat(); self.actions[name] = s end
	return s
end

-- value en -1..1. outcome: "hit" | "whiff" | "parried" | "dodged" | "blocked" | "hurt" | "good" | "bad"
function Memory:recordOutcome(name, outcome, value)
	local s = self:stat(name)
	s.uses = s.uses + 1
	if outcome == "hit" then s.hits = s.hits + 1
	elseif outcome == "whiff" then s.whiffs = s.whiffs + 1
	elseif outcome == "parried" then s.parried = s.parried + 1
	elseif outcome == "dodged" then s.dodged = s.dodged + 1
	elseif outcome == "blocked" then s.blocked = s.blocked + 1 end
	value = math.max(-1, math.min(1, value or 0))
	s.score = s.score * (1 - ALPHA) + ((value + 1) / 2) * ALPHA
	return s
end

function Memory:weaponStat(weaponId)
	local w = self.weapons[weaponId]
	if not w then w = { uses = 0, hits = 0, misses = 0, score = 0.5 }; self.weapons[weaponId] = w end
	return w
end

function Memory:recordWeaponUse(weaponId, success, value)
	local w = self:weaponStat(weaponId)
	w.uses = w.uses + 1
	if success then w.hits = w.hits + 1 else w.misses = w.misses + 1 end
	value = math.max(-1, math.min(1, value or 0))
	w.score = w.score * (1 - ALPHA) + ((value + 1) / 2) * ALPHA
end

-- Matchup aprendido entre mi arma y la del rival. value -1..1 (a mi favor = positivo).
function Memory:recordMatchup(mine, theirs, value)
	local key = mine .. ">" .. theirs
	local m = self.matchups[key]
	if not m then m = { n = 0, score = 0.5 }; self.matchups[key] = m end
	m.n = m.n + 1
	value = math.max(-1, math.min(1, value or 0))
	m.score = m.score * (1 - MATCHUP_ALPHA) + ((value + 1) / 2) * MATCHUP_ALPHA
end

-- Ventaja aprendida del matchup (-1..1). Sin datos, 0.
function Memory:matchupEdge(mine, theirs)
	local m = self.matchups[mine .. ">" .. theirs]
	if not m or m.n < 3 then return 0 end
	return (m.score - 0.5) * 2
end

-- Patrones del rival.
function Memory:rivalRecord(id)
	local r = self.rivals[id]
	if not r then
		r = { samples = {}, counts = {}, total = 0 }
		self.rivals[id] = r
	end
	return r
end

-- Registra un ataque observado del rival. ctx = { band, hpBand }.
function Memory:recordRivalAttack(id, action, ctx)
	local r = self:rivalRecord(id)
	r.counts[action] = (r.counts[action] or 0) + 1
	r.total = r.total + 1
	table.insert(r.samples, { a = action, b = ctx and ctx.band or "?", h = ctx and ctx.hpBand or "?" })
	while #r.samples > MAX_RIVAL_SAMPLES do table.remove(r.samples, 1) end
end

-- Probabilidad de que el rival use `action`, con prior uniforme y contexto si hay datos.
function Memory:predictRival(id, action, band)
	local r = self.rivals[id]
	if not r or r.total == 0 then return 1 / 7 end
	local hits, n = 0, 0
	for _, s in ipairs(r.samples) do
		if (not band) or s.b == band then
			n = n + 1
			if s.a == action then hits = hits + 1 end
		end
	end
	if n < 4 then
		return ((r.counts[action] or 0) + 0.5) / (r.total + 3.5)
	end
	return (hits + 0.5) / (n + 3.5)
end

-- Qué tan predecible es el rival: 0 = al azar, 1 = siempre la misma acción.
function Memory:rivalPredictability(id)
	local r = self.rivals[id]
	if not r or r.total < 6 then return 0 end
	local max = 0
	for _, c in pairs(r.counts) do if c > max then max = c end end
	return max / r.total
end

-- Acción más frecuente del rival en un contexto (para anticipar).
function Memory:rivalFavorite(id, band)
	local r = self.rivals[id]
	if not r then return nil end
	local counts, best, bestN = {}, nil, 0
	for _, s in ipairs(r.samples) do
		if (not band) or s.b == band then
			counts[s.a] = (counts[s.a] or 0) + 1
		end
	end
	for a, c in pairs(counts) do if c > bestN then best, bestN = a, c end end
	return best, bestN
end

function Memory:recordMistake(entry)
	table.insert(self.mistakes, entry)
	while #self.mistakes > MAX_MISTAKES do table.remove(self.mistakes, 1) end
end

function Memory:addLesson(text)
	table.insert(self.lessons, text)
	while #self.lessons > MAX_LESSONS do table.remove(self.lessons, 1) end
end

function Memory:pushHistory(name)
	table.insert(self.history, name)
	while #self.history > Config.Learning.historyLength do table.remove(self.history, 1) end
end

function Memory:streakOf(name)
	local n = 0
	for i = #self.history, 1, -1 do
		if self.history[i] == name then n = n + 1 else break end
	end
	return n
end

function Memory:recentShare(name)
	if #self.history == 0 then return 0 end
	local n = 0
	for _, a in ipairs(self.history) do if a == name then n = n + 1 end end
	return n / #self.history
end

-- Cierra un combate. summary = { won, damageDealt, damageTaken, topMistake, bestAction }
function Memory:endFight(summary)
	local st = self.stats
	st.fights = st.fights + 1
	if summary.won then st.wins = st.wins + 1 else st.losses = st.losses + 1 end
	st.damageDealt = st.damageDealt + (summary.damageDealt or 0)
	st.damageTaken = st.damageTaken + (summary.damageTaken or 0)
	if not summary.won and summary.topMistake then self:addLesson(summary.topMistake)
	elseif summary.won and summary.bestAction then self:addLesson("Funcionó: " .. summary.bestAction) end
	self.history = {}
end

function Memory:winRate()
	if self.stats.fights == 0 then return 0.5 end
	return self.stats.wins / self.stats.fights
end

-- Forma compacta para DataStore. Las muestras por rival se reducen a pares cortos.
function Memory:Serialize()
	local rivals = {}
	for id, r in pairs(self.rivals) do
		local samples = {}
		for _, s in ipairs(r.samples) do samples[#samples + 1] = { s.a, s.b, s.h } end
		rivals[id] = { c = r.counts, t = r.total, s = samples }
	end
	return {
		v = VERSION,
		a = self.actions,
		w = self.weapons,
		m = self.matchups,
		r = rivals,
		e = self.mistakes,
		l = self.lessons,
		st = self.stats,
	}
end

function Memory.Deserialize(data)
	if type(data) ~= "table" then return Memory.new() end
	-- Compatibilidad con la forma antigua (sin "v").
	if not data.v then return Memory.new(data) end
	local rivals = {}
	for id, r in pairs(data.r or {}) do
		local samples = {}
		for _, s in ipairs(r.s or {}) do samples[#samples + 1] = { a = s[1], b = s[2], h = s[3] } end
		rivals[id] = { counts = r.c or {}, total = r.t or 0, samples = samples }
	end
	return Memory.new({
		actions = data.a, weapons = data.w, matchups = data.m, rivals = rivals,
		mistakes = data.e, lessons = data.l, stats = data.st,
	})
end

return Memory
