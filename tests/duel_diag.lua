local Duel = RT.require(RT.core.Duel)
local total = { wins = 0, losses = 0, hitsIA = 0, hitsR = 0, dodge = 0, block = 0, parry = 0 }
for seed = 1, 20 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada" })
	d:Run()
	if d.winner == "IA" then total.wins = total.wins + 1 else total.losses = total.losses + 1 end
	for _, e in ipairs(d.eventLog) do
		if e.kind == "hit" and e.by == "IA" then total.hitsR = total.hitsR + 1 end
		if e.kind == "hit" and e.by == "R" then total.hitsIA = total.hitsIA + 1 end
		if e.kind == "dodged" and e.who == "IA" then total.dodge = total.dodge + 1 end
		if e.kind == "blocked" and e.who == "IA" then total.block = total.block + 1 end
		if e.kind == "parried" and e.who == "IA" then total.parry = total.parry + 1 end
	end
end
print(string.format("20 duelos (Espada vs Espada, dummy): IA %d - dummy %d", total.wins, total.losses))
print(string.format("golpes que conectan: IA=%d  recibidos=%d | esquivas=%d bloqueos=%d paradas=%d",
	total.hitsR, total.hitsIA, total.dodge, total.block, total.parry))
