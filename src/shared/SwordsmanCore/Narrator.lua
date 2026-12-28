-- Narrator.lua
-- Convierte decisiones en frases. La voz depende de la personalidad y del
-- estado interno (confianza, frustración), así que no repite siempre lo mismo.
-- Es una simulación de personalidad: no hay conciencia real detrás.

local Narrator = {}

local ACTION_NAMES = {
	LightAttack = "un golpe ligero",
	HeavyAttack = "un golpe pesado",
	Block = "bloquear",
	Dodge = "esquivar",
	Sidestep = "apartarme a un lado",
	LockOn = "fijar al enemigo",
	Jump = "saltar",
	Ultimate = "mi movimiento definitivo",
	Wait = "esperar",
}

local REASON_TEMPLATES = {
	threat = {
		Dodge = "Veo un golpe llegando en %.2fs. Esquivo antes del impacto.",
		Sidestep = "Golpe en %.2fs. Me aparto de la línea.",
		Block = "Amenaza %s en %.2fs. Bloqueo.",
		Jump = "Barrido bajo cerca. Salto.",
	},
	punish = {
		LightAttack = "Está expuesto tras su golpe. Castigo rápido.",
		HeavyAttack = "Ventana amplia tras su recuperación. Golpe pesado.",
	},
	pressure = {
		LightAttack = "Estoy a distancia de combate. Presiono con un golpe ligero.",
		LockOn = "Lo fijo antes de entrar.",
	},
	wait = {
		Wait = "No tengo una apertura clara. Espero.",
	},
}

local function pick(list, seed)
	return list[(seed % #list) + 1]
end

local PERSONALITY_OPENERS = {
	Disciplinado = { "Paciencia.", "Sin prisa.", "Bien.", "Como debe ser." },
	Orgulloso = { "Mi turno.", "Mírame bien.", "Esto termina aquí.", "No retrocedo." },
	Cauteloso = { "Cuidado.", "Primero sobrevivo.", "Con calma.", "No me confío." },
	Curioso = { "Probemos algo.", "Esto es interesante.", "A ver qué responde.", "Pruebo otra cosa." },
}

-- Explica una decisión.
-- data = { action, best, analysis, personality, style, mistake, mood, memory }
function Narrator.Explain(data)
	local a = data.analysis
	local action = data.action
	local seed = math.floor((a.distance or 0) * 10) + math.floor((data.mood and data.mood.confidence or 0) * 7)
	local opener = pick(PERSONALITY_OPENERS[data.personality.id] or { "" }, seed)
	local body

	if action == "Wait" then
		body = REASON_TEMPLATES.wait.Wait
	elseif a.mostUrgent and (action == "Dodge" or action == "Sidestep" or action == "Block" or action == "Jump") then
		local t = REASON_TEMPLATES.threat[action]
		if action == "Block" then
			body = string.format(t, a.mostUrgent.kind, a.mostUrgent.eta)
		elseif action == "Jump" then
			body = t
		else
			body = string.format(t, a.mostUrgent.eta)
		end
	elseif a.punishTarget and REASON_TEMPLATES.punish[action] then
		body = REASON_TEMPLATES.punish[action]
	elseif REASON_TEMPLATES.pressure[action] then
		body = REASON_TEMPLATES.pressure[action]
	else
		body = "Elijo " .. (ACTION_NAMES[action] or action) .. "."
	end

	local extra = ""
	if a.disadvantage then
		extra = " Estoy en desventaja: cuido la guardia."
	elseif a.trapped then
		extra = " Estoy acorralado; no me conviene retroceder."
	end
	if data.mistake then
		extra = extra .. " (Decisión imperfecta.)"
	end
	if data.mood and data.mood.frustration > 0.6 then
		extra = extra .. " Me estoy frustrando; vuelvo a lo básico."
	end

	return opener .. " " .. body .. extra
end

-- Frase al terminar un combate.
function Narrator.Outcome(won, personalityId)
	if won then
		return ({
			Disciplinado = "Victoria. Cada paso fue necesario.",
			Orgulloso = "Ganado. Lo sabía.",
			Cauteloso = "Gané sin correr riesgos innecesarios.",
			Curioso = "Victoria. Lo que probé funcionó.",
		})[personalityId] or "Victoria."
	end
	return ({
		Disciplinado = "Derrota. Anotaré en qué fallé.",
		Orgulloso = "Derrota. Volveré más fuerte.",
		Cauteloso = "Perdí. Revisaré cuándo me expuse.",
		Curioso = "Perdí. Ahora sé algo que no sabía.",
	})[personalityId] or "Derrota."
end

return Narrator
