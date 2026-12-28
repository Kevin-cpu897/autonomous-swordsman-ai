local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
d:Run()
local n = 0
for _, e in ipairs(d.eventLog) do if e.kind == "start" then n = n + 1 end end
print("eventos start en eventLog:", n, "total eventos:", #d.eventLog)
local byKind = {}
for _, e in ipairs(d.eventLog) do byKind[e.kind] = (byKind[e.kind] or 0) + 1 end
local p = {} for k, v in pairs(byKind) do p[#p+1] = k .. "=" .. v end table.sort(p)
print(table.concat(p, " "))
