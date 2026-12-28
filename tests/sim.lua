-- Simulación de combate: el enemigo tiene una máquina de estados real:
-- idle (1.2–2.7 s) -> ataque (windup 0.4 s) -> recuperación (0.9 s) -> idle.
local Brain = RT.require(RT.core.Brain)

local function runFight(styleId, seed, steps)
	math.randomseed(seed)
	local b = Brain.new({ styleId = styleId, personalityId = "Curioso", difficultyId = "Dificil" })
	b:setMode("auto")
	local counts, total = {}, 0
	local t = 0
	local state, stateEnd = "idle", 1.5
	local attackStart = 0
	for _ = 1, steps do
		t = t + 0.05
		if t >= stateEnd then
			if state == "idle" then
				state = "attack"; attackStart = t; stateEnd = t + 0.4
			elseif state == "attack" then
				state = "recover"; stateEnd = t + 0.9
			else
				state = "idle"; stateEnd = t + 1.2 + math.random() * 1.5
			end
		end
		local attacking = state == "attack"
		local snap = {
			time = t, dt = 0.05,
			self = { pos = {x=0,y=0,z=0}, facing = {x=0,y=0,z=-1}, hp = 100, maxHp = 100, stamina = 100, maxStamina = 100, ult = 0 },
			enemies = { { id = "E", pos = {x=0,y=0,z=-4}, hp = 100, maxHp = 100,
				recoveringUntil = (state == "recover") and stateEnd or nil,
				attack = attacking and { kind = "light", startedAt = attackStart, eta = (attackStart + 0.4) - t } or nil } },
			walls = { nearbyCount = 0, blockedBehind = false },
		}
		local intent = b:tick(snap, t)
		if intent and intent.action and intent.action ~= "Wait" then
			counts[intent.action] = (counts[intent.action] or 0) + 1
			total = total + 1
			b:markUsed(intent.action, t)
		end
	end
	local distinct, top = 0, 0
	for _, c in pairs(counts) do distinct = distinct + 1; if c > top then top = c end end
	return { total = total, distinct = distinct, topShare = total > 0 and top / total or 0, counts = counts }
end

for _, s in ipairs({ "Agresivo", "Defensivo", "Equilibrado", "Veloz", "Estrategico", "Contraataque", "Impredecible" }) do
	local r = runFight(s, 7, 4000)
	local parts = {}
	for k, v in pairs(r.counts) do table.insert(parts, k .. "=" .. v) end
	table.sort(parts)
	print(string.format("%-13s acciones=%4d tipos=%d top=%.0f%%  %s", s, r.total, r.distinct, r.topShare * 100, table.concat(parts, " ")))
end
