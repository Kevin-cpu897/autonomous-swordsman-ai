local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local iaStarts, rStarts, enemyHits, dodges, blocks = {}, {}, 0, 0, 0
while not d.ended and d.elapsed < 60 do
	d:Step()
	for _, e in ipairs(d.eventLog) do end
end
for _, e in ipairs(d.eventLog) do
	if e.kind == "start" then
		if e.who == "IA" then iaStarts[e.action] = (iaStarts[e.action] or 0) + 1 end
		if e.who == "R" then rStarts[e.action] = (rStarts[e.action] or 0) + 1 end
	end
	if e.kind == "hit" and e.who == "IA" then enemyHits = enemyHits + 1 end
	if e.kind == "dodged" and e.who == "IA" then dodges = dodges + 1 end
	if e.kind == "blocked" and e.who == "IA" then blocks = blocks + 1 end
end
local function f(t) local p={} for k,v in pairs(t) do p[#p+1]=k.."="..v end table.sort(p) return table.concat(p," ") end
print("ganador:", d.winner, "t=", string.format("%.1f", d.elapsed), "hpIA", d.me.hp, "hpR", d.rival.hp)
print("IA inicia:", f(iaStarts))
print("R  inicia:", f(rStarts))
print("IA recibió:", enemyHits, " esquivó:", dodges, " bloqueó:", blocks)
