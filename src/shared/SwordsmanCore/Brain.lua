-- Brain.lua
-- Orquestador del espadachín. Recibe lo observable del combate, decide, y aprende
-- de los resultados reales (eventos del motor). Es puro: no toca Roblox.
--
-- Modos de control:
--   "off"    : no actúa.
--   "auto"   : controla al personaje.
--   "paused" : conserva estado, no actúa; se reanuda con "auto".
--   "manual" : el jugador controla; la IA sólo observa y aprende.
--   "shared" : actúa cuando el jugador no pulsa; si pulsa, cede un momento.
--
-- Percibe con retraso de reacción (según dificultad y velocidad del panel):
-- decide con lo que "vio" hace un rato, así no reacciona perfecto.

local Config = require(script.Parent.Config)
local Styles = require(script.Parent.Styles)
local Personality = require(script.Parent.Personality)
local Perception = require(script.Parent.Perception)
local Memory = require(script.Parent.Memory)
local Decision = require(script.Parent.Decision)
local Narrator = require(script.Parent.Narrator)
local Weapons = require(script.Parent.Weapons)
local Positioning = require(script.Parent.Positioning)
local Locomotion = require(script.Parent.Locomotion)

local Brain = {}
Brain.__index = Brain

Brain.TAKEOVER_WINDOW = 1.5

local MODES = { off = true, auto = true, paused = true, manual = true, shared = true }

function Brain.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Brain)
	self.mode = "off"
	self.styleId = opts.styleId or "Equilibrado"
	self.personalityId = opts.personalityId or "Disciplinado"
	self.difficultyId = opts.difficultyId or "Normal"
	self.reactionSpeed = opts.reactionSpeed or Config.Settings.reactionSpeed.default
	self.aggression = opts.aggression or Config.Settings.aggression.default
	self.strategy = opts.strategy or Config.Settings.strategy.default
	self.weaponId = opts.weaponId or "Espada"
	self.allowed = nil
	self.memory = opts.memory and Memory.Deserialize(opts.memory) or Memory.new()
	self.readyAt = {}
	self.snapshots = {}
	self.lastDecisionAt = -math.huge
	self.lastPlayerInputAt = -math.huge
	self.lastAttackAt = nil
	self.lockedUntil = -math.huge
	self.log = {}
	self.fight = nil
	self.rng = opts.rng or math.random
	self.mood = { confidence = 0.5, frustration = 0 }
	self.pendingOutcome = nil
	self.lastRivalSeen = nil
	self.lastRivalPhase = nil
	self.lastRivalAction = nil
	return self
end

-- Ajustes expuestos por el panel -----------------------------------------------
function Brain:style() return Styles.Tuned(self.styleId, self.aggression, self.strategy) end
function Brain:personality() return Personality.Get(self.personalityId) end
function Brain:difficulty() return Config.Difficulty[self.difficultyId] or Config.Difficulty.Normal end

function Brain:setMode(mode)
	assert(MODES[mode], "modo inválido: " .. tostring(mode))
	if (mode == "auto" or mode == "shared") and not self.fight then self:startFight() end
	if mode == "off" then self.fight = nil end
	self.mode = mode
	self:_log("modo", "Modo: " .. mode)
end

function Brain:setStyle(id)
	if Styles.Profiles[id] then self.styleId = id; self:_log("estilo", "Estilo: " .. id) end
end
function Brain:setPersonality(id)
	if Personality.Profiles[id] then self.personalityId = id; self:_log("personalidad", "Personalidad: " .. id) end
end
function Brain:setDifficulty(id)
	if Config.Difficulty[id] then self.difficultyId = id; self:_log("dificultad", "Dificultad: " .. id) end
end
function Brain:setWeapon(id)
	if Weapons.Catalog[id] then self.weaponId = id; self:_log("arma", "Arma: " .. Weapons.Get(id).name) end
end
local function clampSetting(v, s) return math.max(s.min, math.min(s.max, v)) end
function Brain:setReactionSpeed(v) self.reactionSpeed = clampSetting(v, Config.Settings.reactionSpeed) end
function Brain:setAggression(v) self.aggression = clampSetting(v, Config.Settings.aggression) end
function Brain:setStrategy(v) self.strategy = clampSetting(v, Config.Settings.strategy) end

-- Acciones permitidas (nil = todas). Recibe una lista de nombres.
function Brain:setAllowed(list)
	if list == nil then self.allowed = nil; return end
	local t = {}
	for _, name in ipairs(list) do if Config.Actions[name] then t[name] = true end end
	self.allowed = t
end

function Brain:startFight()
	self.fight = {
		damageDealt = 0, damageTaken = 0, dodges = 0, perfectDodges = 0, blocks = 0,
		parries = 0, counters = 0, whiffs = 0, mistakes = {}, actionsUsed = {},
	}
	self.snapshots = {}
	self.lastDecisionAt = -math.huge
	self.lastAttackAt = nil
	self.readyAt = {}
end

-- Notifica la entrada del jugador (sólo afecta al modo compartido).
function Brain:notifyPlayerInput(now)
	self.lastPlayerInputAt = now or 0
end

function Brain:isPlayerTakingOver(now)
	return (now - self.lastPlayerInputAt) < Brain.TAKEOVER_WINDOW
end

-- Registra un resultado de combate y aprende de él.
-- ev = { type, action, rivalId, damage, rivalWeaponId, time, ... }
-- type: "hit" | "whiff" | "dodged" | "perfect_dodge" | "blocked" | "parried" | "countered" | "hurt" | "guardbreak"
function Brain:onEvent(ev)
	local f = self.fight
	local now = ev.time or 0
	local rivalWeapon = ev.rivalWeaponId
	local mine = self.weaponId

	if ev.type == "hit" then
		if f then f.damageDealt = f.damageDealt + (ev.damage or 0) end
		self.memory:recordOutcome(ev.action, "hit", 0.8)
		self.memory:recordWeaponUse(mine, true, 0.8)
		if rivalWeapon then self.memory:recordMatchup(mine, rivalWeapon, 0.7) end
		self.mood.confidence = math.min(1, self.mood.confidence + 0.05)
		self.mood.frustration = math.max(0, self.mood.frustration - 0.1)

	elseif ev.type == "whiff" then
		if f then f.whiffs = f.whiffs + 1 end
		self.memory:recordOutcome(ev.action, "whiff", -0.6)
		self.memory:recordWeaponUse(mine, false, -0.5)
		self:_mistake(now, ev.action, "Fallé el golpe: el rival no estaba al alcance.")
		self.mood.frustration = math.min(1, self.mood.frustration + 0.15)

	elseif ev.type == "hurt" then
		-- ev.defenseAction: la defensa que la IA tenía elegida (o "Wait" si no reaccionó).
		-- Lo emite el puente de combate cuando el espadachín recibe daño.
		if f then f.damageTaken = f.damageTaken + (ev.damage or 0) end
		local act = ev.defenseAction or "Wait"
		self.memory:recordOutcome(act, "bad", -0.8)
		self:_mistake(now, act, "Me alcanzaron: llegué tarde a la defensa.")
		self.mood.frustration = math.min(1, self.mood.frustration + 0.2)
		self.mood.confidence = math.max(0, self.mood.confidence - 0.08)

	elseif ev.type == "dodged" or ev.type == "perfect_dodge" then
		if f then
			f.dodges = f.dodges + 1
			if ev.type == "perfect_dodge" then f.perfectDodges = f.perfectDodges + 1 end
		end
		self.memory:recordOutcome(ev.action, "dodged", ev.type == "perfect_dodge" and 1 or 0.6)
		self.mood.confidence = math.min(1, self.mood.confidence + 0.06)

	elseif ev.type == "blocked" then
		if f then f.blocks = f.blocks + 1 end
		self.memory:recordOutcome(ev.action, "blocked", 0.5)

	elseif ev.type == "parried" then
		if f then f.parries = f.parries + 1 end
		self.memory:recordOutcome(ev.action, "parried", -0.4)
		self:_mistake(now, ev.action, "Me pararon: el golpe quedó expuesto.")

	elseif ev.type == "countered" then
		if f then f.counters = f.counters + 1 end
		self.memory:recordOutcome(ev.action, "hit", 1)
		self.memory:recordWeaponUse(mine, true, 1)
	end

	-- Patrones del rival: cada ataque que observa se registra UNA vez.
	if ev.rivalId and ev.rivalAction then
		self.memory:recordRivalAttack(ev.rivalId, ev.rivalAction, ev.ctx)
	end
end

function Brain:_mistake(now, action, text)
	local entry = { t = now, action = action, text = text }
	self.memory:recordMistake(entry)
	if self.fight then table.insert(self.fight.mistakes, entry) end
	self:_log("error", text, { action = action })
end

-- Observa al rival y registra sus ataques (una vez por ataque, por fase de windup).
function Brain:_observeRival(rival, now, analysis)
	if not rival then return end
	if rival.action and rival.phase == "windup" then
		local key = tostring(rival.id) .. ":" .. rival.action .. ":" .. string.format("%.2f", now - (rival.phaseT or 0))
		if self.lastRivalSeen ~= key then
			self.lastRivalSeen = key
			local ctx = { band = analysis.band, hpBand = analysis.hpRatio > 0.6 and "high" or (analysis.hpRatio > 0.3 and "mid" or "low") }
			self.memory:recordRivalAttack(rival.id, rival.action, ctx)
		end
	end
end

-- Toma el estado observable y devuelve una intención (o nil).
-- snap = { me = observe(self), rivals = { observe(rival) }, arenaHalf, dt }
function Brain:tick(snap, now)

	table.insert(self.snapshots, { t = now, snap = snap })
	local delay = self:difficulty().reactionTime / math.max(self.reactionSpeed, 0.1)
	-- Un golpe ligero se prepara en 0.14 s: la latencia nunca debe ser mayor que eso,
	-- o la IA reaccionaría siempre tarde. Así sigue siendo humana, pero no ciega.
	delay = math.min(delay, Config.Actions.LightAttack.windup * 0.7)
	local perceived = nil
	for i = #self.snapshots, 1, -1 do
		if self.snapshots[i].t <= now - delay then perceived = self.snapshots[i].snap; break end
	end
	while #self.snapshots > 0 and self.snapshots[1].t < now - 2 do table.remove(self.snapshots, 1) end
	if not perceived then return nil end

	if self.mode == "off" or self.mode == "paused" or self.mode == "manual" then return nil end
	if self.mode == "shared" and self:isPlayerTakingOver(now) then return nil end

	-- El tiempo de impacto se mide con el reloj actual, no con la percepción retrasada.
	local analysis = Brain.MergeAnalysis(perceived, snap, now)

	-- Cadencia: normal cada `interval`, pero una amenaza inminente (eta < 0.35 s)
	-- fuerza una decisión nueva. Sin esto, un intervalo de 0.3 s deja pasar un
	-- golpe ligero de 0.14 s de preparación.
	local interval = self:difficulty().decisionInterval / math.max(self.reactionSpeed, 0.1)
	-- Una amenaza en windup o en su golpe activo siempre fuerza decisión nueva.
	local urgent = analysis.mostUrgent and (now - self.lastDecisionAt) >= 0.02
	if not urgent and now - self.lastDecisionAt < interval then
		-- Sin decisión de acción este tick, pero el movimiento sigue siendo autónomo.
		local loco, pos = self:locomotionFor(snap, analysis.target, now)
		self.lastLoco = loco
		self.lastPos = pos
		return { action = nil, locomotion = loco, movement = loco, position = pos, reason = nil }
	end
	self.lastDecisionAt = now

	local rival = analysis.target
	self:_observeRival(rival, now, analysis)

	-- Compromiso: una defensa elegida se mantiene durante su duración, salvo que
	-- la amenaza desaparezca. Sin esto la IA cambia de idea en cada tick.
	if self.commitment and now < self.commitment.untilT then
		if analysis.mostUrgent then
			-- No se vuelve a lanzar la defensa (el motor la rechazaría en cooldown):
			-- sólo se mantiene la postura y no se cambia a otra acción.
			return {
				action = "Wait", movement = { kind = "Hold", speed = 0 },
				reason = "Mantengo la defensa.", analysis = analysis,
				rivalId = rival and rival.id, rivalAction = rival and rival.action,
			}
		end
	end

	local style = self:style()
	local personality = self:personality()
	local difficulty = self:difficulty()

	-- Cuánto lleva el rival sin actuar: si nadie se mueve, el espadachín debe iniciar.
	if rival and rival.action then
		self.rivalIdleSince = nil
	elseif rival then
		self.rivalIdleSince = self.rivalIdleSince or now
	end
	local rivalIdleFor = rival and self.rivalIdleSince and (now - self.rivalIdleSince) or 0

	-- Disponibilidad: la misma regla que aplica el motor (cooldown, energía, ocupado).
	-- Se pasa como función para no duplicar la lógica del motor.
	local meNow = snap.me
	local function canStart(name)
		if not self.canStartFn then return true end
		return self.canStartFn(meNow, name)
	end

	local result = Decision.Choose({
		canStart = canStart,
		rivalIdleFor = rivalIdleFor,
		analysis = analysis,
		me = perceived.me,
		style = style,
		personality = personality,
		difficulty = difficulty,
		cooldowns = self:remainingCooldowns(now),
		allowed = self.allowed,
		memory = self.memory,
		rng = self.rng,
		lastAttackAge = self.lastAttackAt and (now - self.lastAttackAt) or nil,
	})

	local text = Narrator.Explain({
		action = result.action, analysis = analysis, personality = personality,
		mistake = result.mistake, mood = self.mood, weaponId = self.weaponId,
		rivalWeaponId = rival and rival.weaponId,
	})
	self:_log("decision", text, { action = result.action, best = result.best, score = result.score })

	-- El compromiso se fija al confirmar que el motor aceptó la acción (markUsed),
	-- no al decidirla: así no se repite una defensa que el motor ha rechazado.
	self.pendingCommit = (result.action == "Block" or result.action == "Dodge" or result.action == "Sidestep") and result.action or nil

	-- Movimiento: el mismo cerebro decide el destino y la forma de llegar.
	-- Se calcula con el mismo análisis que la acción, así combate y movimiento
	-- salen de una sola decisión.
	local pos = Positioning.Choose({
		me = perceived.me, target = rival, threats = analysis.threats or {},
		punish = analysis.punish, style = style, memory = nil,
	})
	local rush = (analysis.band == "far" or analysis.band == "out") or (analysis.punish ~= nil)
	local loco = Locomotion.Plan(perceived.me, { x = pos.x, z = pos.z }, rival, rush)
	if result.action ~= "Wait" and result.action ~= "LightAttack" and result.action ~= "HeavyAttack" then
		-- Defensas y esquivas: no caminar mientras se ejecutan; mantener la postura.
		loco = { kind = "Hold", dx = 0, dz = 0, speed = 0, sprint = false, facingTarget = nil }
	end

	return {
		action = result.action,
		movement = { kind = loco.kind, dx = loco.dx, dz = loco.dz, speed = loco.speed, sprint = loco.sprint, facingTarget = loco.facingTarget },
		locomotion = loco,
		position = pos,
		reason = text,
		score = result.score,
		scores = result.scores,
		mistake = result.mistake,
		analysis = analysis,
		rivalId = rival and rival.id,
		rivalAction = rival and rival.action,
	}
end

-- Cooldowns restantes en segundos para cada acción (0 = disponible).
function Brain:remainingCooldowns(now)
	local out = {}
	for name, t in pairs(self.readyAt or {}) do
		out[name] = math.max(0, t - (now or 0))
	end
	return out
end

-- Combina la percepción retrasada con el estado en vivo.
-- Las amenazas y los castigos se toman del estado más reciente disponible: una
-- defensa que llega ahora no puede quedar oculta por la latencia de reacción, y
-- una ventana de castigo que está abierta ahora tampoco.
-- La información del mundo (distancias, ángulos, ventaja) sale del análisis
-- retrasado, que es el que el jugador "vería" con su latencia.
function Brain.MergeAnalysis(perceived, snap, now)
	local delayed = Perception.Analyze({ me = perceived.me, rivals = perceived.rivals, arenaHalf = perceived.arenaHalf, time = now })
	local live = Perception.Analyze({ me = snap.me, rivals = snap.rivals or {}, arenaHalf = snap.arenaHalf, time = now })
	-- Regla: lo que está pasando AHORA (fase de golpe, recuperación) se lee en vivo.
	-- La latencia sólo retrasa la decisión; no puede hacer que la IA responda a un
	-- golpe que ya terminó. El análisis retrasado queda sólo para medir distancias
	-- y ventaja, que cambian despacio.
	local out = live
	out.distance = delayed.distance
	out.band = delayed.band
	out.angle = delayed.angle
	out.target = live.target or delayed.target
	out.advantage = delayed.advantage
	out.disadvantage = delayed.disadvantage
	out.hpRatio = delayed.hpRatio
	out.matchup = delayed.matchup
	out.trapped = delayed.trapped
	out.delayedThreat = delayed.mostUrgent
	return out
end

-- Locomoción en cada tick: el movimiento no espera a la cadencia de decisión.
-- Se recalcula con la percepción actual y sólo cambia la forma de avanzar.
-- Si el personaje está ocupado con una defensa, mantiene la postura.
function Brain:locomotionFor(snap, rival, now)
	local me = snap.me
	local busy = me.action ~= nil or me.hitstun > 0 or me.parryStun > 0 or me.blocking
	if busy and not (me.action == "LightAttack" or me.action == "HeavyAttack") then
		return { kind = "Hold", dx = 0, dz = 0, speed = 0, sprint = false, facingTarget = rival and math.atan(rival.z - me.z, rival.x - me.x) or nil }
	end
	local analysis = Perception.Analyze({ me = me, rivals = snap.rivals or {}, arenaHalf = snap.arenaHalf, time = now })
	local pos = Positioning.Choose({
		me = me, target = rival, threats = analysis.threats or {},
		punish = analysis.punish, style = self:style(), memory = nil,
	})
	local rush = (analysis.band == "far" or analysis.band == "out") or (analysis.punish ~= nil)
	local loco = Locomotion.Plan(me, { x = pos.x, z = pos.z }, rival, rush)
	return loco, pos
end

-- Marca una acción como usada (cooldown, historial y ritmo).
function Brain:markUsed(action, now)
	local cfg = Config.Actions[action]
	if not cfg then return end
	if self.pendingCommit == action then
		self.commitment = { action = action, untilT = (now or 0) + (cfg.duration or 0.3) }
	end
	self.pendingCommit = nil
	-- Cooldown guardado como instante de disponibilidad (tiempo absoluto).
	-- Así no depende de descontar en cada tick y no puede quedarse "atascado".
	self.readyAt = self.readyAt or {}
	self.readyAt[action] = (now or 0) + (cfg.cooldown or 0)
	if self.fight then self.fight.actionsUsed[action] = (self.fight.actionsUsed[action] or 0) + 1 end
	self.memory:pushHistory(action)
	if cfg.class == "attack" then self.lastAttackAt = now or 0 end
	if action == "LockOn" then self.lockedUntil = (now or 0) + cfg.duration end
end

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
			dodges = f.dodges or 0, perfectDodges = f.perfectDodges or 0,
			blocks = f.blocks or 0, parries = f.parries or 0, counters = f.counters or 0,
			whiffs = f.whiffs or 0,
		},
		mood = self.mood,
	}
end

-- Cierra el combate: aprende de los errores y lo guarda en la memoria.
function Brain:endFight(won)
	local f = self.fight or {}
	local counts, topMistake, bestAction = {}, nil, nil
	for _, m in ipairs(f.mistakes or {}) do counts[m.action] = (counts[m.action] or 0) + 1 end
	local worst = 0
	for action, c in pairs(counts) do
		if c > worst then worst = c; topMistake = "Patrón a corregir: fallos con " .. action end
	end
	local bestScore = -1
	for action, c in pairs(f.actionsUsed or {}) do
		local s = self.memory:stat(action).score
		if c > 0 and s > bestScore then bestScore = s; bestAction = action end
	end
	self.memory:endFight({
		won = won, damageDealt = f.damageDealt, damageTaken = f.damageTaken,
		topMistake = topMistake, bestAction = bestAction,
	})
	self:_log("fin", (won and "Victoria. " or "Derrota. ") .. (topMistake or "Sin errores destacados."))
	self.fight = nil
	self.readyAt = {}
	self.mode = "off"
	return self.memory:Serialize()
end

return Brain
