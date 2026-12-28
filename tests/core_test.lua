local Brain = RT.require(RT.core.Brain)
local Perception = RT.require(RT.core.Perception)
local Decision = RT.require(RT.core.Decision)
local Memory = RT.require(RT.core.Memory)
local Config = RT.require(RT.core.Config)

local passed, failed = 0, 0
local function check(name, cond, detail)
	if cond then passed = passed + 1; print("  ok   " .. name)
	else failed = failed + 1; print("  FAIL " .. name .. (detail and ("  -> " .. tostring(detail)) or "")) end
end

local function seqRng(values)
	local i = 0
	return function() i = i + 1; return values[((i - 1) % #values) + 1] end
end
local zeroRng = function() return 0.5 end -- ruido neutro (0 tras x*2-1)

local function snap(t, opts)
	opts = opts or {}
	return {
		time = t,
		dt = 0.05,
		self = {
			pos = { x = 0, y = 0, z = 0 }, facing = { x = 0, y = 0, z = -1 },
			hp = opts.hp or 100, maxHp = 100,
			stamina = opts.stamina or 100, maxStamina = 100,
			ult = opts.ult or 0,
		},
		enemies = opts.enemies or {},
		walls = opts.walls or { nearbyCount = 0, blockedBehind = false },
	}
end

local function enemy(id, x, z, extra)
	local e = { id = id, pos = { x = x, y = 0, z = z }, hp = 100, maxHp = 100, state = "idle" }
	for k, v in pairs(extra or {}) do e[k] = v end
	return e
end

-- Ejecuta el cerebro con un snapshot estático hasta que devuelve intención.
local function driveUntilAction(brain, makeSnap, startT, steps)
	local t = startT
	for _ = 1, steps do
		local intent = brain:tick(makeSnap(t), t)
		t = t + 0.05
		if intent then return intent, t end
	end
	return nil, t
end

print("== Percepción")
do
	local a = Perception.Analyze(snap(10, { enemies = { enemy("E1", 3, 0, {
		attack = { kind = "heavy", startedAt = 9.9, eta = 0.5 } } ) } }))
	check("detecta enemigo cercano", a.target and a.target.id == "E1")
	check("distancia correcta", math.abs(a.distance - 3) < 1e-6, a.distance)
	check("rango close", a.range == "close", a.range)
	check("detecta amenaza entrante", a.mostUrgent ~= nil and a.inDanger)
	check("amenaza tipo heavy", a.mostUrgent and a.mostUrgent.kind == "heavy")

	local b = Perception.Analyze(snap(10, { enemies = { enemy("E1", 8, 0, { recoveringUntil = 10.5 }) } }))
	check("oportunidad de castigo al enemigo recuperándose", b.punishTarget ~= nil)

	local c = Perception.Analyze(snap(10, { hp = 20, enemies = { enemy("E1", 3, 0), enemy("E2", 4, 1), enemy("E3", 5, 1) } }))
	check("en desventaja con poca vida y varios enemigos", c.disadvantage == true, c.advantage)
end

print("== Decisión: amenazas")
do
	local style = Styles or RT.require(RT.core.Styles)
	local pers = RT.require(RT.core.Personality)
	local mem = Memory.new()
	local a = Perception.Analyze(snap(10, { enemies = { enemy("E1", 2, 0, {
		attack = { kind = "light", startedAt = 9.95, eta = 0.3 } } ) } }))
	local r = Decision.Choose({
		analysis = a, self = snap(10).self, target = a.target, memory = mem,
		style = style.Get("Equilibrado"), personality = pers.Get("Disciplinado"),
		difficulty = Config.Difficulty.Normal, cooldowns = {}, now = 10,
		allowed = nil, recentDefense = nil, rng = zeroRng,
	})
	check("ante golpe ligero inminente responde con defensa", r.action == "Dodge" or r.action == "Block" or r.action == "Sidestep", r.action)
	check("no elige Wait si hay amenaza", r.action ~= "Wait", r.action)
end

print("== Decisión: sin amenaza espera")
do
	local style = RT.require(RT.core.Styles)
	local pers = RT.require(RT.core.Personality)
	local mem = Memory.new()
	local a = Perception.Analyze(snap(10, { enemies = { enemy("E1", 15, 0) } }))
	local r = Decision.Choose({
		analysis = a, self = snap(10).self, target = a.target, memory = mem,
		style = style.Get("Defensivo"), personality = pers.Get("Disciplinado"),
		difficulty = Config.Difficulty.Dificil, cooldowns = {}, now = 10, rng = zeroRng,
	})
	check("enemigo lejano sin ataque: espera, no se mueve al azar", r.action == "Wait", r.action)
end

print("== Modos de control")
do
	local b = Brain.new({ styleId = "Agresivo", difficultyId = "Pesadilla" })
	local near = function(t) return snap(t, { enemies = { enemy("E1", 3, 0, {
		attack = { kind = "light", startedAt = t - 0.05, eta = 0.35 } }) } }) end

	b.rng = zeroRng
	b:setMode("off")
	local i1 = driveUntilAction(b, near, 1, 40)
	check("modo off no actúa", i1 == nil)

	b:setMode("manual")
	local i2 = driveUntilAction(b, near, 3, 40)
	check("modo manual no actúa (solo observa)", i2 == nil)

	b:setMode("paused")
	local i3 = driveUntilAction(b, near, 5, 40)
	check("modo pausado no actúa", i3 == nil)

	b:setMode("auto")
	local i4 = driveUntilAction(b, near, 7, 40)
	check("modo auto sí actúa", i4 ~= nil)

	-- Compartido: si el jugador pulsa, la IA cede.
	b:setMode("shared")
	b:notifyPlayerInput(20)
	local i5 = driveUntilAction(b, near, 20.01, 10)
	check("compartido: cede mientras el jugador pulsa", i5 == nil)
	local i6 = driveUntilAction(b, near, 22, 40)
	check("compartido: recupera el control tras la ventana", i6 ~= nil)
end

print("== Selección de acciones permitidas")
do
	local b = Brain.new({ styleId = "Agresivo", difficultyId = "Pesadilla" })
	b.rng = zeroRng
	b:setMode("auto")
	b:setAllowed({ "Block" })
	local near = function(t) return snap(t, { enemies = { enemy("E1", 3, 0, {
		attack = { kind = "heavy", startedAt = t - 0.05, eta = 0.8 } }) } }) end
	local intent = driveUntilAction(b, near, 1, 40)
	check("solo usa acciones permitidas", intent and intent.action == "Block", intent and intent.action)
end

print("== Estilos cambian la decisión")
do
	local style = RT.require(RT.core.Styles)
	local pers = RT.require(RT.core.Personality)
	local a = Perception.Analyze(snap(10, { enemies = { enemy("E1", 3, 0) } }))
	local function pick(styleId)
		return Decision.Choose({
			analysis = a, self = snap(10).self, target = a.target, memory = Memory.new(),
			style = style.Get(styleId), personality = pers.Get("Disciplinado"),
			difficulty = Config.Difficulty.Normal, cooldowns = {}, now = 10, rng = zeroRng,
		}).scores
	end
	local ag, df = pick("Agresivo"), pick("Defensivo")
	local agA = ag.LightAttack or 0
	local dfA = df.LightAttack or 0
	check("agresivo puntúa más el ataque que el defensivo", agA > dfA, agA .. " vs " .. dfA)
end

print("== Memoria y aprendizaje")
do
	local m = Memory.new()
	for _ = 1, 10 do m:recordOutcome("HeavyAttack", "whiff", -1) end
	for _ = 1, 10 do m:recordOutcome("LightAttack", "hit", 1) end
	check("aprende que HeavyAttack falla", m:stat("HeavyAttack").score < 0.5, m:stat("HeavyAttack").score)
	check("aprende que LightAttack funciona", m:stat("LightAttack").score > 0.5, m:stat("LightAttack").score)

	for _ = 1, 6 do m:recordEnemyAttack("E9", "heavy", { range = "close" }) end
	check("reconoce patrón de un enemigo", m:predictEnemy("E9", "heavy", { range = "close" }) > 0.5)
	check("predictibilidad alta con un solo golpe", m:enemyPredictability("E9") > 0.9)

	m:pushHistory("Block"); m:pushHistory("Block"); m:pushHistory("Block")
	check("cuenta racha de repetición", m:streakOf("Block") == 3)

	local data = m:Serialize()
	local m2 = Memory.Deserialize(data)
	check("la memoria sobrevive a serializar", m2:stat("LightAttack").uses == 10)

	m:endFight({ won = false, topMistake = "Patrón a corregir: fallos con HeavyAttack" })
	check("registra lección tras derrota", #m.lessons == 1)
	check("cuenta combates", m.stats.fights == 1 and m.stats.losses == 1)
end

print("== Anti-spam: no repite sin motivo")
do
	local style = RT.require(RT.core.Styles)
	local pers = RT.require(RT.core.Personality)
	local mem = Memory.new()
	for _ = 1, 8 do mem:pushHistory("LightAttack") end
	local a = Perception.Analyze(snap(10, { enemies = { enemy("E1", 4, 0) } }))
	local r = Decision.Choose({
		analysis = a, self = snap(10).self, target = a.target, memory = mem,
		style = style.Get("Equilibrado"), personality = pers.Get("Disciplinado"),
		difficulty = Config.Difficulty.Normal, cooldowns = {}, now = 10, rng = zeroRng,
	})
	local lightScore = r.scores.LightAttack or -99
	check("repetir la misma acción la penaliza", lightScore < 2.0, lightScore)
end

print("== Explicaciones")
do
	local b = Brain.new({ styleId = "Agresivo", difficultyId = "Pesadilla" })
	b.rng = zeroRng
	b:setMode("auto")
	local near = function(t) return snap(t, { enemies = { enemy("E1", 3, 0, {
		attack = { kind = "heavy", startedAt = t - 0.05, eta = 0.8 } }) } }) end
	driveUntilAction(b, near, 1, 40)
	check("el registro de decisiones tiene texto", #b.log > 0 and b.log[#b.log].text ~= nil)
end

print(string.format("\nResultado: %d ok, %d fallos", passed, failed))
if failed > 0 then error("tests fallidos: " .. failed) end
