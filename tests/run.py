import sys, os, glob
from lupa import LuaRuntime
here = os.path.dirname(os.path.abspath(__file__))
core = os.path.abspath(os.path.join(here, "..", "src", "shared", "SwordsmanCore"))
files = {os.path.basename(p)[:-4]: p for p in glob.glob(os.path.join(core, "*.lua"))}

lua = LuaRuntime(unpack_returned_tuples=True)
shim_src = open(os.path.join(here, "robloxshim.lua")).read()
shim = lua.execute(shim_src)
lua.globals()["RT"] = shim.new(lua.table_from(files))
# require "Config" etc. son accesibles como RT.core.X
code = open(os.path.join(here, sys.argv[1])).read()
try:
    lua.execute(code)
except Exception as e:
    print("FAIL:", e)
    sys.exit(1)
