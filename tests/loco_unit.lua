local L = RT.require(RT.core.Locomotion)
local ok, fail = 0, 0
local function check(name, cond, d)
	if cond then ok = ok + 1; print("  ok   " .. name) else fail = fail + 1; print("  FAIL " .. name .. (d and (" -> " .. tostring(d)) or "")) end
end
local me = { x = 0, z = 0, facing = 0 }
local rival = { x = 10, z = 0 }
local p = L.Plan(me, { x = 5, z = 0 }, rival, true)
check("acercarse de frente con prisa -> Run", p.kind == "Run", p.kind)
local q = L.Plan(me, { x = 5, z = 0 }, rival, false)
check("acercarse sin prisa -> Walk", q.kind == "Walk", q.kind)
local r = L.Plan(me, { x = -3, z = 0 }, rival, false)
check("alejarse del rival -> Retreat", r.kind == "Retreat", r.kind)
check("retroceder mira al rival", math.abs(r.facingTarget) < 1e-6, r.facingTarget)
local s = L.Plan(me, { x = 0, z = 4 }, rival, false)
check("destino lateral -> Strafe", s.kind == "Strafe", s.kind)
local h = L.Plan(me, { x = 0.1, z = 0 }, rival, false)
check("ya en el destino -> Hold", h.kind == "Hold" and h.speed == 0, h.kind)
local e = L.Plan(me, { x = 8, z = 0 }, nil, true)
check("explorando sin rival -> Run", e.kind == "Run", e.kind)
print(string.format("%d ok, %d fallos", ok, fail))
if fail > 0 then error("fallos") end
