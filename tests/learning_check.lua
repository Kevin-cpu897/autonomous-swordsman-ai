-- ¿La memoria cambia de verdad la conducta entre combates?
local Duel = RT.require(RT.core.Duel)
local Memory = RT.require(RT.core.Memory)

local function run(seed, memData)
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { difficultyId = "Dificil", memory = memData } })
	d:Run()
	local stats = { won = d.winner == "IA", light = 0, heavy = 0, dodge = 0, block = 0 }
	for _, e in ipairs(d.eventLog) do
		if e.kind == "start" and e.who == "IA" then
			if e.action == "LightAttack" then stats.light = stats.light + 1 end
			if e.action == "HeavyAttack" then stats.heavy = stats.heavy + 1 end
			if e.action == "Dodge" then stats.dodge = stats.dodge + 1 end
			if e.action == "Block" then stats.block = stats.block + 1 end
		end
	end
	return d, stats
end

-- Primera tanda: memoria vacía. Segunda: memoria de la primera tanda.
local mem = nil
local wins1, wins2 = 0, 0
for seed = 1, 10 do
	local d = run(seed, mem)
	if d.winner == "IA" then wins1 = wins1 + 1 end
	mem = d:Finish()
end
local rivalsKnown = 0
for _ in pairs(mem.r or {}) do rivalsKnown = rivalsKnown + 1 end
print("tanda 1 (sin memoria) victorias:", wins1, " muestras de rival guardadas:", rivalsKnown)
print("fin de tanda: fights=", mem.st.fights, " wins=", mem.st.wins)
