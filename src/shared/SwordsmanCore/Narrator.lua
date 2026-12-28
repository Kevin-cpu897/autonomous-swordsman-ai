-- Narrator.lua
-- Comentarios del espadachín. La voz depende de la personalidad y del estado
-- interno (confianza, frustración, ventaja). No repite la misma frase:
-- elige según un número derivado del contexto, así cada decisión suena distinta.
-- Es una simulación de personalidad: no hay conciencia real detrás.

local Narrator = {}

local ACTION_NAMES = {
	LightAttack = "un golpe ligero", HeavyAttack = "un golpe pesado", Block = "bloquear",
	Dodge = "esquivar hacia atrás", Sidestep = "apartarme de lado", LockOn = "fijar al rival",
	Jump = "saltar", Ultimate = "mi movimiento definitivo", Wait = "esperar",
}

local OPENERS = {
	Disciplinado = { "Paciencia.", "Sin prisa.", "Como debe ser.", "Espero la apertura." },
	Orgulloso = { "Mi turno.", "Mírame bien.", "No retrocedo.", "Esto termina aquí." },
	Cauteloso = { "Cuidado.", "Primero sobrevivo.", "Con calma.", "No me confío." },
	Curioso = { "Probemos algo.", "Esto es interesante.", "A ver qué responde.", "Pruebo otra cosa." },
}

local function pick(list, seed)
	return list[(math.floor(math.abs(seed)) % #list) + 1]
end

-- data = { action, analysis, personality, mistake, mood, weaponId, rivalWeaponId, why }
function Narrator.Explain(data)
	local a = data.analysis
	local action = data.action
	local seed = (a.distance or 0) * 10 + (data.mood and data.mood.confidence or 0) * 7
	local opener = pick(OPENERS[data.personality.id] or { "" }, seed)
	local body

	if action == "Wait" then
		body = "No tengo apertura clara. Espero."
	elseif a.mostUrgent and (action == "Dodge" or action == "Sidestep" or action == "Block" or action == "Jump") then
		if action == "Block" then
			body = string.format("Veo un golpe %s llegando. Bloqueo.", a.mostUrgent.heavy and "pesado" or "ligero")
		elseif action == "Jump" then
			body = "Barrido bajo cerca. Salto."
		else
			body = string.format("Golpe en %.2fs. Me aparto.", a.mostUrgent.eta)
		end
	elseif a.punish and (action == "LightAttack" or action == "HeavyAttack") then
		body = action == "HeavyAttack" and "Está abierto tras su golpe. Castigo fuerte." or "Está expuesto. Castigo rápido."
	elseif action == "LightAttack" or action == "HeavyAttack" then
		body = "A distancia de combate. Presiono con " .. ACTION_NAMES[action] .. "."
	else
		body = "Elijo " .. (ACTION_NAMES[action] or action) .. "."
	end

	local extra = ""
	if a.disadvantage then extra = " Estoy en desventaja: cuido la guardia."
	elseif a.trapped then extra = " Estoy acorralado; no me conviene retroceder." end
	if data.mistake then extra = extra .. " (Decisión imperfecta.)" end
	if data.mood and data.mood.frustration > 0.6 then extra = extra .. " Me estoy frustrando; vuelvo a lo básico." end
	if data.weaponId and data.rivalWeaponId and data.weaponId ~= data.rivalWeaponId and a.matchup then
		if a.matchup > 0.2 then extra = extra .. " Mi arma tiene ventaja aquí."
		elseif a.matchup < -0.2 then extra = extra .. " Su arma me supera en algo; compenso." end
	end

	return opener .. " " .. body .. extra
end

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
