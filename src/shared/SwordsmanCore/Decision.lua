-- Decision.lua
-- Puntúa las acciones disponibles y elige una. Es un sistema de utilidad:
-- cada acción recibe una puntuación por la situación actual, que después
-- se modula por estilo, personalidad, memoria, variedad y coste.
-- "Esperar" es una opción de primera clase: si nada supera ese umbral, no se actúa.

local Config = require(script.Parent.Config)
local Styles = require(script.Parent.Styles)
local Personality = require(script.Parent.Personality)

local Decision = {}

local function clamp(x, a, b) return math.max(a, math.min(b, x)) end

-- Ventana de esquiva: tiempo que queda hasta el impacto dentro del rango útil.
local function inDodgeWindow(eta)
	return eta >= Config.Timing.dodgeWindowMin and eta <= Config.Timing.dodgeWindowMax
end

-- Puntuación base de cada acción según la situación. Devuelve nil si no aplica.
-- ctx = { analysis, self, memory, style, personality, now, cooldowns, allowed }
local function baseScores(ctx)
	local a = ctx.analysis
	local me = ctx.self
	local scores = {}

	-- 1) Amenaza inminente: defensa.
	if a.mostUrgent then
		local t = a.mostUrgent
		local eta = t.eta
		if inDodgeWindow(eta) and t.kind ~= "ult" then
			-- Esquiva perfecta si el golpe aún no llega, pero sin salir a ciegas.
			scores.Dodge = 3.0 + (t.severity * 0.6)
			scores.Sidestep = 2.6 + (t.severity * 0.4)
			if a.trapped then scores.Dodge = scores.Dodge - 1.2 end -- acorralado: esquivar atrás no sirve
		end
		if eta >= 0.2 or t.kind == "ult" then
			scores.Block = 2.4 + (t.severity * 0.8)
		end
		if t.kind == "ult" then
			scores.Block = (scores.Block or 0) + 1.0
			scores.Dodge = (scores.Dodge or 0) + 0.8
		end
		-- Salto contra barridos bajos: sólo si el enemigo está cerca y el golpe es ligero.
		if t.kind == "light" and t.distance < 3.5 and inDodgeWindow(eta) then
			scores.Jump = 1.0
		end
	end

	-- 2) Castigo: el enemigo está recuperándose y podemos golpear.
	if a.punishTarget and a.punishTarget.distance <= 7 then
		local win = a.punishTarget.windowLeft
		scores.LightAttack = (scores.LightAttack or 0) + 3.2
		if win > 0.5 then scores.HeavyAttack = (scores.HeavyAttack or 0) + 3.4 end
	end

	-- 3) Contraataque: se acaba de esquivar o bloquear con éxito.
	if ctx.recentDefense and ctx.recentDefense.age < 0.6 then
		scores.LightAttack = (scores.LightAttack or 0) + 2.0
		scores.HeavyAttack = (scores.HeavyAttack or 0) + 1.2
	end

	-- 4) Presión a distancia de combate.
	if a.target then
		local r = a.range
		if r == "close" then
			scores.LightAttack = (scores.LightAttack or 0) + 1.8
			if not a.mostUrgent then scores.HeavyAttack = (scores.HeavyAttack or 0) + 0.6 end
		elseif r == "mid" then
			scores.LockOn = (scores.LockOn or 0) + 0.8
			scores.LightAttack = (scores.LightAttack or 0) + 0.3
		else -- far: no atacar a ciegas
			scores.Wait = (scores.Wait or 0) + 1.0
		end

		if not ctx.locked and a.distance <= 12 then
			scores.LockOn = (scores.LockOn or 0) + 0.9
		end
	end

	-- 5) Ultimate: sólo cuando la carga está llena y el momento es bueno.
	if me.ult and me.ult >= 1 and a.target then
		local enemyLow = a.target.hp / math.max(a.target.maxHp, 1) < 0.4
		if enemyLow or a.advantage > 0.1 or a.punishTarget then
			scores.Ultimate = 2.6 + (enemyLow and 1.0 or 0) + math.max(a.advantage, 0)
		end
	end

	-- 6) Sin amenazas ni objetivos: esperar.
	if not a.mostUrgent and not a.punishTarget and (not a.target or a.distance > 10) then
		scores.Wait = (scores.Wait or 0) + 1.5
	end

	-- 7) Desventaja: priorizar defensa y reserva.
	if a.disadvantage then
		scores.Block = (scores.Block or 0) + 0.7
		scores.LightAttack = (scores.LightAttack or 0) - 0.4
		scores.HeavyAttack = (scores.HeavyAttack or 0) - 0.8
	end

	return scores
end

-- Coste de energía y disponibilidad (cooldown).
local function available(ctx, name, cfg)
	local me = ctx.self
	local reserve = ctx.style.reserve + ctx.personality.reserveAdd
	if cfg.cost > 0 and (me.stamina - cfg.cost) < reserve and name ~= "Ultimate" then
		return false
	end
	if name == "Ultimate" and (me.ult or 0) < 1 then return false end
	local readyAt = ctx.cooldowns[name] or 0
	if ctx.now < readyAt then return false end
	return true
end

-- Acciones que el usuario ha permitido.
local function allowedBy(ctx, name)
	return ctx.allowed == nil or ctx.allowed[name] == true
end

-- Decide. Devuelve { action, score, scores = {...}, reason, runnerUp, waitScore }
function Decision.Choose(ctx)
	local style = ctx.style
	local personality = ctx.personality
	local memory = ctx.memory
	local difficulty = ctx.difficulty
	local rng = ctx.rng or math.random

	local base = baseScores(ctx)
	local final = {}
	local reasons = {}

	for name, cfg in pairs(Config.Actions) do
		if name ~= "Wait" then
			local score = base[name]
			if score and score > 0 and allowedBy(ctx, name) and available(ctx, name, cfg) then
				-- Peso por clase según el estilo.
				local classW = (style.weights[cfg.class] or 1.0)
				score = score * classW

				-- Sesgos concretos del estilo y la personalidad.
				if name == "LightAttack" then score = score * style.lightBias end
				if name == "HeavyAttack" then
					score = score * style.heavyBias * personality.heavyMult
				end
				if name == "Ultimate" then score = score * style.ultBias * personality.ultMult end
				if name == "LockOn" then score = score * personality.lockMult end
				if cfg.class == "attack" and ctx.recentDefense and ctx.recentDefense.age < 0.6 then
					score = score * style.counterBias
				end
				local cm = personality.classMult[cfg.class]
				if cm then score = score * cm end

				-- Memoria: lo que le ha funcionado antes.
				local s = memory:stat(name)
				if s.uses >= 3 then
					local learned = (s.score - 0.5) * 2 -- -1..1
					score = score + learned * style.memoryWeight * 0.6
				end

				-- Predicción: si el enemigo suele lanzar el golpe que esta acción contrarresta.
				if ctx.target and ctx.analysis.mostUrgent then
					local kind = ctx.analysis.mostUrgent.kind
					local pKind = memory:predictEnemy(ctx.target.id, kind, { range = ctx.analysis.range })
					if (name == "Block" and kind == "heavy") or (name == "Dodge" and kind == "light") then
						score = score + pKind * style.strategy * 0.5
					end
				end

				-- Variedad: penalizar repetir la misma acción sin motivo.
				local streak = memory:streakOf(name)
				local share = memory:recentShare(name)
				local repeatPen = Config.Learning.repeatPenalty * streak * personality.repeatMult
				repeatPen = repeatPen + math.max(share - 0.4, 0) * 2
				-- Excepción: presionar un castigo o una amenaza no se penaliza igual.
				if ctx.analysis.mostUrgent or ctx.analysis.punishTarget then
					repeatPen = repeatPen * 0.4
				end
				score = score - repeatPen

				-- Variedad deliberada para personalidades curiosas.
				if personality.varietyBonus > 0 and streak == 0 then
					score = score + personality.varietyBonus * 0.2
				end

				-- Ruido: pequeño, acotado por dificultad y estilo.
				local noise = (difficulty.noise * personality.noiseMult)
				  + style.unpredictability * 0.25
				score = score + (rng() * 2 - 1) * noise

				-- Penalizar acciones de bajo impacto cuando no hay motivo claro (evitar movimientos innecesarios).
				if cfg.class == "move" and not ctx.analysis.mostUrgent then
					score = score - 0.6
				end

				-- Presión sin motivo: atacar a un enemigo que no ataca ni está expuesto
				-- sólo tiene sentido si el estilo es impaciente. Los estilos pacientes
				-- esperan la apertura, y todos respetan un tiempo de recuperación propio.
				if cfg.class == "attack" and not ctx.analysis.mostUrgent and not ctx.analysis.punishTarget then
					local idle = ctx.analysis.target and not ctx.analysis.target.attack and not ctx.analysis.target.recoveringUntil
					if idle then
						score = score - (0.6 + style.patience * 1.4)
					end
				end
				-- Ritmo: sin motivo claro, no atacar antes de que pase el tempo del estilo.
				-- Contra un enemigo cerrado (no ataca, no se recupera) el espadachín
				-- paciente espera más entre presiones: el tempo se alarga según paciencia.
				if cfg.class == "attack" and ctx.lastAttackAge and not ctx.analysis.mostUrgent and not ctx.analysis.punishTarget then
					local tempo = style.tempo
					local tgt = ctx.analysis.target
					if tgt and not tgt.attack and not tgt.recoveringUntil then
						tempo = tempo * (1 + style.patience * 2)
					end
					if ctx.lastAttackAge < tempo then
						score = score - 3.0
					end
				end

				final[name] = score
			end
		end
	end

	-- Opción "esperar": base por paciencia y disciplina.
	local waitScore = 0.7 + style.patience * 0.8 + personality.waitBonus
	waitScore = waitScore + ((base.Wait or 0) * style.weights.wait)
	if ctx.analysis.mostUrgent then waitScore = waitScore - 1.2 end
	if ctx.analysis.punishTarget then waitScore = waitScore - 0.8 end
	if allowedBy(ctx, "Wait") == false then waitScore = -math.huge end
	final.Wait = waitScore + (rng() * 2 - 1) * difficulty.noise * 0.5

	-- Ordenar.
	local ranked = {}
	for name, sc in pairs(final) do table.insert(ranked, { name = name, score = sc }) end
	table.sort(ranked, function(x, y) return x.score > y.score end)

	local best = ranked[1]
	local chosen = best

	-- Errores: a veces elige la segunda opción (más probable con personalidades impulsivas).
	local mistake = difficulty.mistakeChance * personality.mistakeMult * (1 - personality.discipline * 0.5)
	if ranked[2] and chosen.name ~= "Wait" and rng() < mistake then
		chosen = ranked[2]
		table.insert(reasons, "decisión imperfecta")
	end

	return {
		action = chosen.name,
		score = chosen.score,
		best = best.name,
		runnerUp = ranked[2] and ranked[2].name or nil,
		scores = final,
		waitScore = waitScore,
		mistake = (chosen ~= best),
		reasons = reasons,
	}
end

return Decision
