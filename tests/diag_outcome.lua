local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local res = {}
while not d.ended and d.elapsed < 60 do
	d:Step()
	for _, e in ipairs(d.eventLog) do
		if e.who == "IA" and (e.kind == "dodged" or e.kind == "blocked" or e.kind == "hit" or e.kind == "parried") then
			res[e.kind] = (res[e.kind] or 0) + 1
		end
		if e.by == "IA" and (e.kind == "dodged" or e.kind == "hit" or e.kind == "blocked" or e.kind == "parried") then
			res["mine_" .. e.kind] = (res["mine_" .. e.kind] or 0) + 1
		end
	end
	d.eventLog = {}
end
local p={} for k,v in pairs(res) do p[#p+1]=k.."="..v end table.sort(p)
print(table.concat(p, " "))
