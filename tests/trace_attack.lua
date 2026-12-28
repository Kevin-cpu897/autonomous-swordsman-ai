local Duel = RT.require(RT.core.Duel)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada" })
local shown = 0
while not d.ended and d.elapsed < 30 and shown < 3 do
	local prevAct = d.rival.action
	d:Step()
	if d.rival.action == "LightAttack" and d.rival.phase == "windup" and d.rival.phaseT < 0.03 then
		shown = shown + 1
		print(string.format("== golpe rival t=%.2f  dist=%.2f", d.elapsed, math.sqrt((d.rival.x-d.me.x)^2+(d.rival.z-d.me.z)^2)))
		-- Estado de lo que la IA ve en este instante (sin retraso)
		local snap = { me = d.combat:observe("IA"), rivals = { d.combat:observe("R") }, arenaHalf = 28, time = d.elapsed }
		local RT_P = RT.require(RT.core.Perception)
		local a = RT_P.Analyze(snap)
		print("  percibe: mostUrgent=" .. tostring(a.mostUrgent ~= nil) .. " band=" .. tostring(a.band) .. " eta=" .. (a.mostUrgent and string.format("%.2f", a.mostUrgent.eta) or "-"))
		print("  ia action=" .. tostring(d.me.action) .. " blocking=" .. tostring(d.me.blocking))
		local i = d.lastIntent
		print("  última intención IA: " .. (i and i.action or "nil") .. " (decidida en t=" .. string.format("%.2f", d.brain.lastDecisionAt) .. ")")
	end
end
