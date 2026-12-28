local Positioning = RT.require(RT.core.Positioning)
local Config = RT.require(RT.core.Config)
local ok, fail = 0, 0
local function check(name, cond, detail)
	if cond then ok = ok + 1; print("  ok   " .. name)
	else fail = fail + 1; print("  FAIL " .. name .. (detail and (" -> " .. tostring(detail)) or "")) end
end
local me = { id = "IA", x = 0, z = 0, facing = 0, weaponId = "Espada", stamina = 100 }
local rival = { id = "R", x = 20, z = 0, facing = math.pi, weaponId = "Espada", hp = 100, maxHp = 100 }
local ctx = { me = me, target = rival, threats = {}, punish = nil, style = { desiredBand = "mid" }, memory = nil }
local p = Positioning.Choose(ctx)
check("con rival lejano se acerca", p.x > 2, p.x)
check("no sale de la arena", math.abs(p.x) <= 28 and math.abs(p.z) <= 28)
-- rival a alcance: no debería alejarse fuera de rango
local near = { id = "R", x = 5, z = 0, facing = math.pi, weaponId = "Espada", hp = 100, maxHp = 100 }
local p2 = Positioning.Choose({ me = me, target = near, threats = {}, punish = nil, style = { desiredBand = "mid" } })
local d2 = math.sqrt((p2.x - near.x)^2 + (p2.z - near.z)^2)
check("con rival a alcance mantiene distancia útil", d2 > 1 and d2 < 7.5, d2)
-- en un borde: se aleja del borde
local edge = { id = "IA", x = 27.5, z = 0, facing = 0, weaponId = "Espada", stamina = 100 }
local p3 = Positioning.Choose({ me = edge, target = nil, threats = {}, punish = nil, style = { desiredBand = "mid" } })
check("en el borde no se queda pegada al límite", math.abs(p3.x) < 27.5 or math.abs(p3.z) < 27.5, p3.x)
print(string.format("%d ok, %d fallos", ok, fail))
if fail > 0 then error("fallos") end
