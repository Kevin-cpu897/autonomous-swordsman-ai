local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local res = {}
local function add(k) res[k] = (res[k] or 0) + 1 end
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	while not d.ended and d.elapsed < 40 do
		d:Step()
		for _, e in ipairs(d.eventLog) do
			if e.who == "IA" then add(e.kind .. (e.action and ("/" .. e.action) or "")) end
		end
	end
end
local p = {} for k, v in pairs(res) do p[#p+1] = k .. "=" .. v end table.sort(p)
print(table.concat(p, "  "))
