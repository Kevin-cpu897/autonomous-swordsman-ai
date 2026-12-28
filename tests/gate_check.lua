local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local refused, accepted = {}, {}
local orig = d.combat.startAction
d.combat.startAction = function(self, f, name)
	local ok = orig(self, f, name)
	local key = name
	if f.id == "IA" then
		if ok then accepted[key] = (accepted[key] or 0) + 1 else refused[key] = (refused[key] or 0) + 1 end
	end
	return ok
end
for i = 1, 800 do d:Step(); if d.ended then break end end
local function f(t) local p={} for k,v in pairs(t) do p[#p+1]=k.."="..v end table.sort(p) return table.concat(p," ") end
print("IA aceptadas:", f(accepted))
print("IA rechazadas:", f(refused))
