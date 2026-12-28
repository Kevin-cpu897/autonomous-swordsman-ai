local bad, n = 0, 0
for name, path in pairs(RT.core._children and {} or {}) do end
local files = {}
for name, inst in pairs(RT.core._children) do files[#files + 1] = inst._file end
for _, path in ipairs(files) do
	n = n + 1
	local f = io.open(path, "r"); local src = f:read("a"); f:close()
	local fn, err = load(src, "@" .. path)
	if not fn then bad = bad + 1; print("SYNTAX " .. path .. ": " .. tostring(err)) end
end
print("core modules syntax-checked:", n, "errors:", bad)
if bad > 0 then error("syntax errors") end
