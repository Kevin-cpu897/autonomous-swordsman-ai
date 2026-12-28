local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local d = Duel.new({ seed = 3, myWeapon = "Espada", rivalWeapon = "Espada",
	brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
	rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
local kinds, moveFrames, totalFrames = {}, 0, 0
local startX, minX, maxX = d.me.x, d.me.x, d.me.x
local prevX, prevZ = d.me.x, d.me.z
local stillFrames = 0
while not d.ended and d.elapsed < 40 do
	d:Step()
	totalFrames = totalFrames + 1
	local it = d.lastIntent
	if it and it.locomotion then kinds[it.locomotion.kind] = (kinds[it.locomotion.kind] or 0) + 1 end
	local moved = math.abs(d.me.x - prevX) + math.abs(d.me.z - prevZ)
	if moved > 1e-4 then moveFrames = moveFrames + 1 end
	prevX, prevZ = d.me.x, d.me.z
	minX, maxX = math.min(minX, d.me.x), math.max(maxX, d.me.x)
end
local p = {} for k, v in pairs(kinds) do p[#p+1] = k .. "=" .. v end table.sort(p)
print(string.format("frames con desplazamiento: %d de %d (%.0f%%)", moveFrames, totalFrames, 100 * moveFrames / totalFrames))
print("tipos de locomoción decididos:", table.concat(p, " "))
print(string.format("rango recorrido en X: %.2f -> %.2f", minX, maxX))
print("ganador:", tostring(d.winner), " hpIA", d.me.hp, " hpR", d.rival.hp)
