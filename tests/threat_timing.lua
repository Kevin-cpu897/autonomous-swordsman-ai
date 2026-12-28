local Duel = RT.require(RT.core.Duel)
local Config = RT.require(RT.core.Config)
local d = Duel.new({ seed = 1, myWeapon = "Espada", rivalWeapon = "Espada" })
local shown = 0
local inWindow, outWindow = 0, 0
while not d.ended and d.elapsed < 30 and shown < 12 do
	d:Step()
	local rv = d.rival
	if rv.action == "LightAttack" and rv.phase == "windup" then
		local eta = Config.Actions.LightAttack.windup - rv.phaseT
		local dist = math.sqrt((rv.x - d.me.x)^2 + (rv.z - d.me.z)^2)
		shown = shown + 1
		print(string.format("t=%.2f windup eta=%.2fs dist=%.2f  IAaction=%s  IAphase=%s", d.elapsed, eta, dist, tostring(d.me.action), tostring(d.me.phase)))
	end
end
