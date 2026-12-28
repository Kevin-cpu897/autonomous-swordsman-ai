-- Bridge.lua
-- Une el motor de combate con el cerebro. Convierte los eventos crudos del motor
-- (hit, dodged, parried, blocked, whiff...) en resultados desde el punto de vista
-- del espadachín, y los entrega a Brain:onEvent. Es la única vía de aprendizaje.
--
-- Uso: local bridge = Bridge.new(combat, brain, selfId)
--      cada paso: bridge:Process()  (llamar después de combat:step)

local Bridge = {}
Bridge.__index = Bridge

function Bridge.new(combat, brain, selfId)
	return setmetatable({ combat = combat, brain = brain, selfId = selfId, lastDefense = nil }, Bridge)
end

-- Registra la defensa elegida por la IA para atribuirle luego los resultados.
function Bridge:NoteDefense(action)
	self.lastDefense = action
end

function Bridge:Process()
	local c = self.combat
	local me = self.selfId
	for _, e in ipairs(c.events) do
		local mine = (e.who == me) or (e.by == me)
		if mine then
			local rivalId = (e.who == me) and e.by or e.who
			local rival = c:get(rivalId)
			local rivalWeapon = rival and rival.weaponId
			local rivalAction = rival and rival.action
			local ctx = nil
			if rival then
				local d = math.sqrt((rival.x - c:get(me).x) ^ 2 + (rival.z - c:get(me).z) ^ 2)
				ctx = { band = d < 3 and "close" or (d < 6 and "mid" or "far"), hpBand = "mid" }
			end

			if e.kind == "hit" and e.by == me then
				self.brain:onEvent({ type = "hit", action = e.action, damage = e.damage,
					rivalWeaponId = rivalWeapon, time = c.time })
			elseif e.kind == "hit" and e.who == me then
				self.brain:onEvent({ type = "hurt", damage = e.damage, defenseAction = self.lastDefense or "Wait",
					time = c.time, rivalId = e.by, rivalAction = e.action, ctx = ctx })
			elseif e.kind == "dodged" and e.who == me then
				self.brain:onEvent({ type = e.perfect and "perfect_dodge" or "dodged",
					action = self.lastDefense or "Dodge", time = c.time,
					rivalId = e.by, rivalAction = e.action, ctx = ctx })
			elseif e.kind == "dodged" and e.by == me then
				-- Mi golpe fue esquivado.
				self.brain:onEvent({ type = "whiff", action = e.action, time = c.time })
			elseif e.kind == "blocked" and e.who == me then
				self.brain:onEvent({ type = "blocked", action = self.lastDefense or "Block", time = c.time,
					rivalId = e.by, rivalAction = e.action, ctx = ctx })
			elseif e.kind == "parried" and e.who == me then
				self.brain:onEvent({ type = "parried", action = e.action, time = c.time })
			elseif e.kind == "parried" and e.by == me then
				self.brain:onEvent({ type = "countered", action = e.action, time = c.time })
			elseif e.kind == "whiff" and e.who == me then
				self.brain:onEvent({ type = "whiff", action = e.action, time = c.time })
			end
		end
	end
end

return Bridge
