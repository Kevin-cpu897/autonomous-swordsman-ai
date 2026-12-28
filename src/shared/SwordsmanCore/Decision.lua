-- Decision.lua
-- Elige la acción del espadachín. Sistema de utilidad con cuatro capas:
--   1) Reflejos: responder a una amenaza que llega (esquiva, bloqueo, salto).
--   2) Oportunidad: castigar una recuperación, contraatacar tras una parada.
--   3) Plan: presión, distancia y combos según el arma y el estilo.
--   4) Modulación: memoria, predicción del rival, personalidad, ritmo, ruido y errores.
-- "Esperar" es una opción de primera clase y gana cuando no hay motivo claro.

local Config = require(script.Parent.Config)
local Weapons = require(script.Parent.Weapons)
local Personality = require(script.Parent.Personality)

local Decision = {}

local function clamp(x, a, b) return math.max(a, math.min(b, x)) end

-- Movimientos disponibles (la capa de Roblox los traduce a desplazamiento).
-- Se eligen aparte de las acciones de combate.
local function chooseMovement(ctx, a)
	local style = ctx.style
	local w = Weapons.Get(ctx.me.weaponId)
	if not a.target then return { kind = "Hold", speed = 0 } end
	-- Si el rival está fuera de mi alcance preferido, me acerco; si está demasiado cerca, me alejo.
	local pref = w.profile.preferredRange
	if style.desiredBand == "close" then pref = w.reach * 0.5
	elseif style.desiredBand == "far" then pref = w.reach * 1.4 end
	if a.mostUrgent and a.mostUrgent.distance < w.reach * 0.6 then
		return { kind = "Retreat", speed = Config.Movement.Retreat.speed }
	end
	if a.distance > pref + 0.8 then
		return { kind = "Advance", speed = Config.Movement.Advance.speed }
	end
	if a.distance < pref - 1.2 then
		return { kind = "Retreat", speed = Config.Movement.Retreat.speed }
	end
	if style.circle then
		return { kind = "Circle", speed = Config.Movement.Circle.speed }
	end
	return { kind = "Hold", speed = 0 }
end

-- Puntuaciones base por situación.
local function baseScores(ctx, a)
	local s = {}
	local w = Weapons.Get(ctx.me.weaponId)
	local me = ctx.me

	-- 1) Reflejos.
	if a.mostUrgent then
		local t = a.mostUrgent
		-- Esquiva: se evalúa mientras el golpe aún no ha conectado. La ventana incluye
		-- el tiempo en que la esquiva llega a tiempo (iframes) aunque el golpe esté a 0.
		if t.window > 0 or t.eta >= Config.Timing.dodgeWindowMin then
			if t.eta <= Config.Timing.dodgeWindowMax + 0.2 then
				s.Dodge = 3.2 + t.severity * 0.7
				s.Sidestep = 2.4 + t.severity * 0.3
				if a.trapped then s.Dodge = s.Dodge - 1.4 end
			end
		end
		-- Bloqueo: si el impacto está lejos o es pesado.
		if t.eta > 0.12 or t.heavy then
			s.Block = 2.6 + t.severity * 0.6 + (w.guardBreak < 0.4 and 0 or -0.3)
		end
		-- Salto ante barridos (golpes ligeros cerca).
		if not t.heavy and t.distance < 3.2 and t.eta > 0.05 then s.Jump = 1.0 end
	end

	-- 2) Oportunidades.
	if a.punish then
		local win = a.punish.windowLeft
		s.LightAttack = (s.LightAttack or 0) + 3.0
		if win > 0.3 and w.reach >= 4 then s.HeavyAttack = (s.HeavyAttack or 0) + 3.2 * w.heavyMult end
		if me.counterWindow and me.counterWindow > 0 then
			s.LightAttack = (s.LightAttack or 0) + 1.2
		end
	end
	if me.counterWindow and me.counterWindow > 0 and not a.mostUrgent then
		s.LightAttack = (s.LightAttack or 0) + 1.5
		s.HeavyAttack = (s.HeavyAttack or 0) + 0.8
	end

	-- 3) Plan por distancia.
	if a.target then
		if a.band == "close" then
			s.LightAttack = (s.LightAttack or 0) + 1.9
			if not a.mostUrgent then s.HeavyAttack = (s.HeavyAttack or 0) + 0.7 end
		elseif a.band == "mid" then
			s.LockOn = (s.LockOn or 0) + 0.6
			s.LightAttack = (s.LightAttack or 0) + 0.4
		else
			s.Wait = (s.Wait or 0) + 0.8
		end
		if not me.locked and a.distance <= w.reach * 1.5 then
			s.LockOn = (s.LockOn or 0) + 0.7
		end
		-- Armas de alcance largo prefieren combatir desde lejos.
		if w.profile.preferredRange > 5 and a.band == "far" then
			s.Wait = (s.Wait or 0) + 0.4
		end
	end

	-- 4) Combos: un arma con combos largos sigue la cadena.
	if w.profile.prefersCombo and me.comboStep and me.comboStep > 0 and me.comboStep < w.comboMax and a.band ~= "out" then
		s.LightAttack = (s.LightAttack or 0) + 1.0
	end

	-- 5) Ultimate.
	if me.ult >= Config.Combat.ultMax and a.target then
		local low = a.target.hp / math.max(a.target.maxHp, 1) < 0.4
		if low or a.advantage > 0.1 or a.punish then
			s.Ultimate = 2.7 + (low and 1.0 or 0) + math.max(a.advantage, 0)
		end
	end

	-- 6) Sin motivo: esperar, pero no para siempre. Si el rival tampoco actúa,
	-- el espadachín acorta la distancia y presiona: dos bandos que esperan se
	-- quedarían quietos. "Paciencia" sólo significa aguantar un tiempo razonable.
	if not a.mostUrgent and not a.punish and (not a.target or a.distance > w.reach * 2) then
		s.Wait = (s.Wait or 0) + 1.5
	end
	if a.target and not a.mostUrgent and not a.punish and a.band ~= "close" then
		local idleFor = ctx.rivalIdleFor or 0
		local boredom = math.min(idleFor / 2.5, 1.0)
		s.LightAttack = (s.LightAttack or 0) + 0.4 + boredom * 1.4
		s.Wait = (s.Wait or 0) - boredom * 0.8
	end

	-- 7) Desventaja: defensa primero.
	if a.disadvantage then
		s.Block = (s.Block or 0) + 0.6
		s.LightAttack = (s.LightAttack or 0) - 0.4
		s.HeavyAttack = (s.HeavyAttack or 0) - 0.8
	end

	-- 8) Ventaja clara: presiona más.
	if a.advantage > 0.4 and not a.mostUrgent then
		s.LightAttack = (s.LightAttack or 0) + 0.5
	end

	return s
end

-- Coste real en energía de defender contra el golpe actual.
-- Bloquear cuesta según el daño que absorbe; esquivar, un coste fijo.
local function defenceCost(ctx, name)
	local t = ctx.analysis.mostUrgent
	local dmg = 8
	if t then
		local cfg = Config.Actions[t.action] or Config.Actions.LightAttack
		dmg = cfg.damage or 8
	end
	if name == "Block" then
		return dmg * (1 - Config.Actions.Block.reduction) * Config.Combat.blockDrain
	end
	return Config.Actions[name].cost or 0
end

local function available(ctx, name, cfg)
	-- Primero la regla del motor: si el motor la rechazaría, no se decide.
	if ctx.canStart and not ctx.canStart(name) then return false end
	local me = ctx.me
	local reserve = ctx.style.reserve or 10
	reserve = reserve + ctx.personality.reserveAdd
	if name == "Block" then
		-- Bloquear sólo si la energía después del coste no cae por debajo de la reserva,
		-- o si el golpe es pesado y no hay alternativa.
		local after = me.stamina - defenceCost(ctx, name)
		local heavy = ctx.analysis.mostUrgent and ctx.analysis.mostUrgent.heavy
		if after < reserve and not heavy then return false end
	end
	if cfg.cost and cfg.cost > 0 and (me.stamina - cfg.cost) < reserve then
		-- Esquivar en peligro puede gastar la reserva.
		if not (name == "Dodge" and ctx.analysis.mostUrgent) then return false end
	end
	if name == "Ultimate" and me.ult < Config.Combat.ultMax then return false end
	if (ctx.cooldowns[name] or 0) > 0 then return false end
	return true
end

-- Decide la acción. ctx = { analysis, me, style, personality, difficulty, cooldowns,
--   allowed, memory, rivalId, rng, lastAttackAge }
function Decision.Choose(ctx)
	local a = ctx.analysis
	local style = ctx.style
	local personality = ctx.personality
	local difficulty = ctx.difficulty
	local memory = ctx.memory
	local rng = ctx.rng or math.random
	local w = Weapons.Get(ctx.me.weaponId)

	local base = baseScores(ctx, a)
	local final, reasons = {}, {}

	for name, cfg in pairs(Config.Actions) do
		if name ~= "Wait" then
			local score = base[name]
			local allowedOk = ctx.allowed == nil or ctx.allowed[name] == true
			if score and score > -1 and allowedOk and available(ctx, name, cfg) then
				-- Peso por clase según el estilo.
				score = score * (style.weights[cfg.class] or 1.0)

				-- Sesgos por acción concreta.
				if name == "LightAttack" then score = score * (0.6 + style.aggression * 0.8) end
				if name == "HeavyAttack" then score = score * personality.heavyMult * (0.5 + style.aggression * 0.8) * (1 + (w.heavyMult - 1) * 0.5) end
				if name == "Ultimate" then score = score * personality.ultMult end
				if name == "LockOn" and personality.classMult.focus then score = score * personality.classMult.focus end
				local cm = personality.classMult[cfg.class]
				if cm then score = score * cm end

				-- Memoria: lo que le ha funcionado antes.
				local s = memory:stat(name)
				if s.uses >= 3 then
					local learned = (s.score - 0.5) * 2
					score = score + learned * style.memoryWeight * 0.6
				end

				-- Anticipación: si el rival suele lanzar algo que esta acción contrarresta.
				if a.target and a.mostUrgent then
					local kind = a.mostUrgent.action
					local p = memory:predictRival(a.target.id, kind, a.band)
					if (name == "Block" and a.mostUrgent.heavy) or (name == "Dodge" and not a.mostUrgent.heavy) then
						score = score + p * style.strategy * 0.5
					end
				end
				-- Matchup aprendido: ventaja de arma contra este rival.
				if a.target then
					local edge = memory:matchupEdge(ctx.me.weaponId, a.target.weaponId)
					if cfg.class == "attack" then score = score + edge * 0.5 * style.strategy end
				end

				-- Ritmo y variedad.
				local streak = memory:streakOf(name)
				local share = memory:recentShare(name)
				local repeatPen = Config.Learning.repeatPenalty * streak * personality.repeatMult
				repeatPen = repeatPen + math.max(share - 0.4, 0) * 2
				if a.mostUrgent or a.punish then repeatPen = repeatPen * 0.4 end
				score = score - repeatPen
				if personality.varietyBonus > 0 and streak == 0 then
					score = score + personality.varietyBonus * 0.2
				end

				-- Ritmo de ataques sin motivo.
				if cfg.class == "attack" and not a.mostUrgent and not a.punish and ctx.lastAttackAge then
					local tempo = style.tempo
					if a.target and not a.target.action then tempo = tempo * (1 + style.patience * 2) end
					if ctx.lastAttackAge < tempo then score = score - 3.0 end
				end

				-- Ruido.
				local noise = difficulty.noise * personality.noiseMult + style.unpredictability * 0.25
				score = score + (rng() * 2 - 1) * noise

				-- Acciones de bajo impacto sin motivo.
				if cfg.class == "move" and not a.mostUrgent then score = score - 0.6 end

				if score > -1 then final[name] = score end
			end
		end
	end

	-- Opción de esperar: paciencia y disciplina.
	local waitScore = 0.7 + style.patience * 0.8 + personality.waitBonus + ((base.Wait or 0) * style.weights.wait)
	if a.mostUrgent then
		-- Con una amenaza real, esperar casi nunca es la respuesta correcta.
		-- Se castiga fuerte: sólo gana cuando ninguna defensa es posible.
		waitScore = waitScore - 6.0
	end
	if a.punish then waitScore = waitScore - 0.8 end
	if ctx.allowed and ctx.allowed.Wait == false then waitScore = -math.huge end
	final.Wait = waitScore + (rng() * 2 - 1) * difficulty.noise * 0.5

	local ranked = {}
	for name, sc in pairs(final) do table.insert(ranked, { name = name, score = sc }) end
	table.sort(ranked, function(x, y) return x.score > y.score or (x.score == y.score and x.name < y.name) end)

	local best = ranked[1]
	local chosen = best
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
		mistake = chosen ~= best,
		movement = chooseMovement(ctx, a),
		reasons = reasons,
	}
end

return Decision
