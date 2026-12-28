-- Brain.lua
-- Orquestador del espadachín. Puro (sin Roblox): recibe snapshots, devuelve
-- intenciones. El servidor es quien las traduce a acciones reales (ActionAdapter).
--
-- Modos de control:
--   "off"     : la IA no actúa.
--   "auto"    : la IA controla al personaje.
--   "paused"  : la IA conserva su estado pero no actúa. Se reanuda con "auto".
--   "manual"  : el jugador controla todo; la IA sólo observa y aprende.
--   "shared"  : la IA actúa cuando el jugador está inactivo; si el jugador
--               pulsa algo, toma el control durante un rato (takeoverWindow).
--
-- Percibe con retraso: decide con el snapshot de hace `reactionTime` segundos,
-- así no reacciona perfectamente a golpes que aún no ha visto.

local Config = require(script.Parent.Config)
local Styles = require(script.Parent.Styles)
local Personality = require(script.Parent.Personality)
local Perception = require(script.Parent.Perception)
local Memory = require(script.Parent.Memory)
local Decision = require(script.Parent.Decision)
local Narrator = require(script.Parent.Narrator)

local Brain = {}
Brain.__index = Brain

Brain.TAKEOVER_WINDOW = 1.5 -- segundos que la IA cede tras una pulsación del jugador en modo compartido

function Brain.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Brain)
	self.mode = "off"
	self.styleId = opts.styleId or "Equilibrado"
	self.personalityId = opts.personalityId or "Disciplinado"
	self.difficultyId = opts.difficultyId or "Normal"
	self.reactionSpeed = opts.reactionSpeed or 1.0 -- multiplicador del usuario (0.5..2)
	self.allowed = opts.allowed or nil            -- nil = todas; o tabla { [name] = true }
	self.memory = opts.memory and Memory.new(opts.memory) or Memory.new()
	self.cooldowns = {}
	self.snapshots = {}                           -- buffer para el retraso de reacción
	self.seenAttacks = {}                         -- ataques ya registrados (evita contarlos dos veces)
	self.lastDecisionAt = -math.huge
	self.lastPlayerInputAt = -math.huge
	self.recentDefense = nil                      -- { kind, age } para contraataques
	self.log = {}                                 -- registro de decisiones (para el panel)
	self.fight = nil
	self.rng = opts.rng or math.random
	self.mood = { confidence = 0.5, frustration = 0 }
	return self
end

function Brain:style() return Styles.Get(self.styleId) end
function Brain:personality() return Personality.Get(self.personalityId) end
function Brain:difficulty() return Config.Difficulty[self.difficultyId] or Config.Difficulty.Normal end

function Brain:setMode(mode)
	local valid = { off = true, auto = true, paused = true, manual = true, shared = true }
	assert(valid[mode], "modo inválido: " .. tostring(mode))
	if mode == "auto" or mode == "shared" then
		if not self.fight then self:startFight() end
	end
	if mode == "off" then self.fight = nil end
	self.mode = mode
	self:_log("modo", "Modo: " .. mode)
end

function Brain:setStyle(id) self.styleId = Styles.Profiles[id] and id or self.styleId; self:_log("estilo", "Estilo: " .. self.styleId) end
function Brain:setPersonality(id) self.personalityId = Personality.Profiles[id] and id or self.personalityId; self:_log("personalidad", "Personalidad: " .. self.personalityId) end
function Brain:setDifficulty(id) self.difficultyId = Config.Difficulty[id] and id or self.difficultyId; self:_log("dificultad", "Dificultad: " .. self.difficultyId) end
function Brain:setReactionSpeed(v) self.reactionSpeed = math.max(0.5, math.min(2, v)) end

-- Selección de acciones permitidas (nil = todas).
function Brain:setAllowed(list)
	if list == nil then self.allowed = nil; return end
	local t = {}
	for _, name in ipairs(list) do
		if Config.Actions[name] then t[name] = true end
	end
	self.allowed = t
end

function Brain:startFight()
	self.fight = {
		startedAt = 0, damageDealt = 0, damageTaken = 0, dodges = 0, blocks = 0,
		counters = 0, perfectDodges = 0, mistakes = {}, actionsUsed = {}, lastHp = nil,
	}
end

-- Registra un evento de combate y lo aprende.
-- ev = { type = "hit"|"hit_taken"|"dodged"|"blocked"|"whiff"|"countered"|"perfect_dodge", action, enemyId, kind, damage, time }
function Brain:onEvent(ev)
	local f = self.fight
	local now = ev.time or 0
	if ev.type == "hit" then
		if f then f.damageDealt = f.damageDealt + (ev.damage or 0) end
		self.memory:recordOutcome(ev.action, "hit", 0.7)
		self.mood.confidence = math.min(1, self.mood.confidence + 0.05)
		self.mood.frustration = math.max(0, self.mood.frustration - 0.1)
	elseif ev.type == "whiff" then
		self.memory:recordOutcome(ev.action, "whiff", -0.6)
		self:_mistake(now, ev.action, "Fallé el golpe: el enemigo no estaba al alcance o se apartó.")
		self.mood.frustration = math.min(1, self.mood.frustration + 0.15)
	elseif ev.type == "hit_taken" then
		if f then f.damageTaken = f.damageTaken + (ev.damage or 0) end
		self.memory:recordOutcome(ev.defenseAction or "Wait", "bad", -0.8)
		self:_mistake(now, ev.defenseAction or "Wait", "Me alcanzaron: llegué tarde a la defensa.")
		self.mood.frustration = math.min(1, self.mood.frustration + 0.2)
		self.mood.confidence = math.max(0, self.mood.confidence - 0.08)
	elseif ev.type == "dodged" or ev.type == "perfect_dodge" then
		if f then
			f.dodges = f.dodges + 1
			if ev.type == "perfect_dodge" then f.perfectDodges = f.perfectDodges + 1 end
		end
		self.memory:recordOutcome(ev.action, "good", ev.type == "perfect_dodge" and 1 or 0.6)
		self.recentDefense = { kind = "dodge", age = 0 }
		self.mood.confidence = math.min(1, self.mood.confidence + 0.06)
	elseif ev.type == "blocked" then
		if f then f.blocks = f.blocks + 1 end
		self.memory:recordOutcome(ev.action, "good", 0.5)
		self.recentDefense = { kind = "block", age = 0 }
	elseif ev.type == "countered" then
		if f then f.counters = f.counters + 1 end
		self.memory:recordOutcome(ev.action, "hit", 1)
		self.memory:recordPreference(ev.action)
	end

	-- Patrones enemigos: cada ataque que se observa se registra.
	if ev.enemyId and ev.kind then
		self.memory:recordEnemyAttack(ev.enemyId, ev.kind, ev.ctx)
	end
end

function Brain:_mistake(now, action, text)
	local entry = { t = now, action = action, text = text }
	self.memory:recordMistake(entry)
	if self.fight then table.insert(self.fight.mistakes, entry) end
	self:_log("error", text, { action = action })
end

-- El jugador pulsó algo (sólo importa en modo compartido).
function Brain:notifyPlayerInput(now)
	self.lastPlayerInputAt = now or 0
end

function Brain:isPlayerTakingOver(now)
	return (now - self.lastPlayerInputAt) < Brain.TAKEOVER_WINDOW
end

-- Cooldown registrado tras una acción ejecutada.
function Brain:markUsed(action, now)
	local cfg = Config.Actions[action]
	if not cfg then return end
	self.cooldowns[action] = (now or 0) + (cfg.cooldown or 0)
	if self.fight then
		self.fight.actionsUsed[action] = (self.fight.actionsUsed[action] or 0) + 1
	end
	self.memory:pushHistory(action)
	self.memory:recordPreference(action)
	if cfg.class == "attack" then self.lastAttackAt = now or 0 end
	if action == "LockOn" then self.lockedUntil = (now or 0) + 3.0 end
end

-- Toma un snapshot y devuelve la intención (o nil si no actúa).
-- snap: ver Perception.lua. now: segundos.
function Brain:tick(snap, now)
	if self.recentDefense then
		self.recentDefense.age = self.recentDefense.age + (snap.dt or 0)
		if self.recentDefense.age > 0.8 then self.recentDefense = nil end
	end

	-- Guardar snapshot para el retraso de reacción.
	table.insert(self.snapshots, { t = now, snap = snap })
	local delay = self:difficulty().reactionTime / math.max(self.reactionSpeed, 0.1)
	delay = delay / self:style().reactionMult
	local perceived = nil
	for i = #self.snapshots, 1, -1 do
		if self.snapshots[i].t <= now - delay then perceived = self.snapshots[i].snap; break end
	end
	while #self.snapshots > 0 and self.snapshots[1].t < now - 2 do table.remove(self.snapshots, 1) end
	if not perceived then return nil end

	if self.mode == "off" or self.mode == "paused" or self.mode == "manual" then
		return nil
	end
	if self.mode == "shared" and self:isPlayerTakingOver(now) then
		return nil
	end

	local diffInterval = self:difficulty().decisionInterval / math.max(self.reactionSpeed, 0.1)
	if now - self.lastDecisionAt < diffInterval then return nil end
	self.lastDecisionAt = now

	-- La percepción está retrasada, pero el tiempo de impacto debe medirse con el
	-- reloj actual: así la esquiva no se calcula con un tiempo que ya pasó.
	local current = {}
	for k, v in pairs(perceived) do current[k] = v end
	current.time = now

	local analysis = Perception.Analyze(current)
	-- Reconocer ataque entrante: se registra UNA vez por ataque (enemigo + inicio).
	if analysis.mostUrgent then
		local e = analysis.mostUrgent.enemy
		local key = tostring(e.id) .. ":" .. tostring(e.attack and e.attack.startedAt)
		if not self.seenAttacks[key] then
			self.seenAttacks[key] = true
			self.memory:recordEnemyAttack(e.id, analysis.mostUrgent.kind, {
				range = analysis.range,
				hpBand = analysis.hpRatio > 0.6 and "high" or (analysis.hpRatio > 0.3 and "mid" or "low"),
			})
		end
	end
	for k in pairs(self.seenAttacks) do
		local startedAt = tonumber(k:match(":(.+)$"))
		if startedAt and now - startedAt > 5 then self.seenAttacks[k] = nil end
	end

	local result = Decision.Choose({
		analysis = analysis,
		self = perceived.self,
		target = analysis.target,
		memory = self.memory,
		style = self:style(),
		personality = self:personality(),
		difficulty = self:difficulty(),
		cooldowns = self.cooldowns,
		now = now,
		allowed = self.allowed,
		recentDefense = self.recentDefense,
		lastAttackAge = self.lastAttackAt and (now - self.lastAttackAt) or nil,
		locked = now < (self.lockedUntil or -math.huge),
		rng = self.rng,
	})

	local text = Narrator.Explain({
		action = result.action,
		best = result.best,
		analysis = analysis,
		personality = self:personality(),
		style = self:style(),
		mistake = result.mistake,
		mood = self.mood,
		memory = self.memory,
	})
	self:_log("decision", text, { action = result.action, score = result.score, best = result.best })

	if result.action == "Wait" then
		return { action = "Wait", duration = Config.Actions.Wait.duration, reason = text, scores = result.scores }
	end

	return {
		action = result.action,
		reason = text,
		score = result.score,
		scores = result.scores,
		mistake = result.mistake,
		analysis = analysis,
	}
end

-- Registro de decisiones. Se recorta para no crecer sin límite.
function Brain:_log(kind, text, data)
	table.insert(self.log, { kind = kind, text = text, data = data })
	while #self.log > 80 do table.remove(self.log, 1) end
end

function Brain:getStats()
	local f = self.fight or {}
	return {
		winRate = self.memory:winRate(),
		fights = self.memory.stats.fights,
		wins = self.memory.stats.wins,
		losses = self.memory.stats.losses,
		damageDealt = self.memory.stats.damageDealt,
		damageTaken = self.memory.stats.damageTaken,
		current = {
			damageDealt = f.damageDealt or 0, damageTaken = f.damageTaken or 0,
			dodges = f.dodges or 0, blocks = f.blocks or 0, counters = f.counters or 0,
			perfectDodges = f.perfectDodges or 0,
		},
		mood = self.mood,
	}
end

-- Cierra el combate actual y consolida el aprendizaje.
function Brain:endFight(won)
	local f = self.fight or {}
	local topMistake, bestAction
	local counts = {}
	for _, m in ipairs(f.mistakes or {}) do
		counts[m.action] = (counts[m.action] or 0) + 1
	end
	local worst = -1
	for action, c in pairs(counts) do
		if c > worst then worst = c; topMistake = "Patrón a corregir: fallos con " .. action end
	end
	local bestScore = -1
	for action, c in pairs(f.actionsUsed or {}) do
		local s = self.memory:stat(action).score
		if s > bestScore and c > 0 then bestScore = s; bestAction = action end
	end
	self.memory:endFight({
		won = won, damageDealt = f.damageDealt, damageTaken = f.damageTaken,
		dodges = f.dodges, blocks = f.blocks, counters = f.counters,
		perfectDodges = f.perfectDodges, topMistake = topMistake, bestAction = bestAction,
	})
	self:_log("fin", (won and "Victoria. " or "Derrota. ") .. (topMistake or "Sin errores destacados."))
	self.fight = nil
	self.cooldowns = {}
	self.mode = "off"
	return self.memory:Serialize()
end

return Brain
