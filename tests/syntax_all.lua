local paths = {}
for _, p in ipairs({ "src/server/Swordsman/Init.server.lua","src/server/Swordsman/Sensors.lua","src/server/Swordsman/ActionAdapter.lua","src/server/Swordsman/SwordsmanController.lua","src/client/Panel.client.lua" }) do paths[#paths+1]=p end
local bad = 0
for _, p in ipairs(paths) do
	local f = io.open(p, "r"); local src = f:read("a"); f:close()
	local fn, err = load(src, "@" .. p)
	if not fn then bad = bad + 1; print("SYNTAX " .. p .. ": " .. tostring(err)) end
end
print("server/client files:", #paths, "syntax errors:", bad)
if bad > 0 then error("syntax") end
