local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
for i = 1, 600 do d:Step() end
local p = {}
local counts = {}
for _, l in ipairs(d.brain.log) do counts[l.kind] = (counts[l.kind] or 0) + 1 end
for k, v in pairs(counts) do p[#p+1] = k .. "=" .. v end
print("log IA:", table.concat(p, " "))
print(string.format("IA pos (%.2f,%.2f) R pos (%.2f,%.2f) dist=%.2f", d.me.x, d.me.z, d.rival.x, d.rival.z,
	math.sqrt((d.me.x-d.rival.x)^2+(d.me.z-d.rival.z)^2)))
print("IA stamina", d.me.stamina, "R stamina", d.rival.stamina)
local last = {}
for i = math.max(1, #d.brain.log - 4), #d.brain.log do last[#last+1] = d.brain.log[i].text end
print(table.concat(last, "\n"))
