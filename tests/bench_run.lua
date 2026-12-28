local src = io.open(TESTS.Bench, "r"):read("a")
local B = load(src, "@Bench", "t", _G)()
local rows = {}
for _, pair in ipairs({
	{ "Espada vs Defensivo", { style = "Defensivo", weapon = "Espada" } },
	{ "Espada vs Agresivo", { style = "Agresivo", weapon = "Espada" } },
	{ "Espada vs Contraataque", { style = "Contraataque", weapon = "Espada" } },
}) do
	local r = B.run(8, { mine = { style = "Equilibrado", weapon = "Espada" }, rival = pair[2] }, 100)
	print(B.line(pair[1], r))
end
