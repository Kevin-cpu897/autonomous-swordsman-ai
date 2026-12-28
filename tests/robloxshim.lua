-- robloxshim.lua
-- Emula script.Parent.X y require de Roblox sobre archivos reales.
-- Recibe `files` = { NombreModulo = "/ruta/absoluta.lua", ... } desde run.py.

local M = {}

function M.new(files)
	local cache = {}
	local core = { Name = "SwordsmanCore", _children = {} }
	setmetatable(core, { __index = function(t, k)
		return rawget(t, "_children")[k] or rawget(t, k)
	end })

	for name, path in pairs(files) do
		core._children[name] = { Name = name, Parent = core, _file = path }
	end

	local function readSource(path)
		local f = assert(io.open(path, "r"))
		local src = f:read("a")
		f:close()
		return src
	end

	local function require_(inst)
		assert(type(inst) == "table" and inst._file, "require espera un ModuleScript")
		if cache[inst] ~= nil then return cache[inst] end
		local env = setmetatable({ script = inst, require = require_ }, { __index = _G })
		local chunk, err = load(readSource(inst._file), "@" .. inst._file, "t", env)
		assert(chunk, err)
		local result = chunk()
		cache[inst] = result
		return result
	end

	return { require = require_, core = core, script = { Name = "Test", Parent = core } }
end

return M
