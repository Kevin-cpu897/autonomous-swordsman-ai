import sys, os, glob
from lupa import LuaRuntime
here = os.path.dirname(os.path.abspath(__file__))
core = os.path.abspath(os.path.join(here, "..", "src", "shared", "SwordsmanCore"))
files = {os.path.basename(p)[:-4]: p for p in glob.glob(os.path.join(core, "*.lua"))}
testmods = {os.path.basename(p)[:-4]: p for p in glob.glob(os.path.join(here, "*.lua")) if not os.path.basename(p).startswith("run")}

lua = LuaRuntime(unpack_returned_tuples=True)
shim_src = open(os.path.join(here, "robloxshim.lua")).read()
shim = lua.execute(shim_src)
lua.globals()["RT"] = shim.new(lua.table_from(files))
lua.globals()["TESTS"] = lua.table_from(testmods)
# require "Config" etc. son accesibles como RT.core.X
code = open(os.path.join(here, sys.argv[1])).read()
try:
    lua.execute(code)
except Exception as e:
    print("FAIL:", e)
    sys.exit(1)
