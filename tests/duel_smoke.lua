local Duel = RT.require(RT.core.Duel)
local Weapons = RT.require(RT.core.Weapons)
local wins, losses, draws, ends = 0, 0, 0, 0
local maxElapsed = 0
for seed = 1, 20 do
	local d = Duel.new({ seed = seed, myWeapon = Weapons.Order[(seed % 7) + 1], rivalWeapon = "Espada" })
	local w = d:Run()
	if d.elapsed > maxElapsed then maxElapsed = d.elapsed end
	if w == "IA" then wins = wins + 1 elseif w == "R" then losses = losses + 1 else draws = draws + 1 end
	d:Finish()
end
print(string.format("20 duelos vs dummy: IA %d, dummy %d, empates %d  (duración máx %.1fs)", wins, losses, draws, maxElapsed))
