local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 2, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Agresivo", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local tally = {}
for i = 1, 800 do
	d:Step()
	local it = d.lastIntent
	if it then
		local k = it.action .. (it.movement and ("/" .. it.movement.kind) or "")
		tally[k] = (tally[k] or 0) + 1
	end
	if d.ended then break end
end
local p = {} for k, v in pairs(tally) do p[#p+1] = k .. "=" .. v end table.sort(p)
print("intenciones IA:", table.concat(p, "  "))
print("IA action ahora:", tostring(d.me.action), " stamina:", string.format("%.0f", d.me.stamina))
print("cooldowns IA:", (function() local t={} for k,v in pairs(d.brain.cooldowns) do t[#t+1]=k.."="..string.format("%.2f",v) end return table.concat(t," ") end)())
