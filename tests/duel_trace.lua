local Duel = RT.require(RT.core.Duel)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada" })
local counts, threatSeen, threatAnswered = {}, 0, 0
while not d.ended and d.elapsed < 60 do
	local before = #d.brain.log
	d:Step()
	local intent = d.lastIntent
	if intent then
		counts[intent.action] = (counts[intent.action] or 0) + 1
		if intent.analysis and intent.analysis.mostUrgent then
			threatSeen = threatSeen + 1
			local a = intent.action
			if a == "Dodge" or a == "Sidestep" or a == "Block" or a == "Jump" then threatAnswered = threatAnswered + 1 end
		end
	end
end
local p = {} for k, v in pairs(counts) do p[#p+1] = k .. "=" .. v end table.sort(p)
print("decisiones:", table.concat(p, " "))
print(string.format("amenazas vistas por la IA: %d, respondidas con defensa: %d", threatSeen, threatAnswered))
print("ataques del rival (eventos 'start' con who=R):")
local starts = 0
for _, e in ipairs(d.combat.events) do end
print("rival hp", d.rival.hp, "ia hp", d.me.hp)
