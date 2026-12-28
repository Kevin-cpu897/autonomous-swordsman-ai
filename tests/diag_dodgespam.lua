local Duel = RT.require(RT.core.Duel)
local Brain = RT.require(RT.core.Brain)
local decisions, startsAccepted, startsRefused = 0, 0, 0
local threatFrames = 0
for seed = 1, 6 do
	local d = Duel.new({ seed = seed, myWeapon = "Espada", rivalWeapon = "Espada",
		brainOpts = { styleId = "Equilibrado", difficultyId = "Dificil" },
		rivalBrain = Brain.new({ styleId = "Defensivo", personalityId = "Orgulloso", difficultyId = "Dificil" }) })
	local orig = d.combat.startAction
	d.combat.startAction = function(self, f, name)
		local ok = orig(self, f, name)
		if f.id == "IA" and name == "Dodge" then if ok then startsAccepted = startsAccepted + 1 else startsRefused = startsRefused + 1 end end
		return ok
	end
	while not d.ended and d.elapsed < 40 do
		local before = d.brain.lastDecisionAt
		d:Step()
		if d.lastIntent and d.brain.lastDecisionAt ~= before and d.lastIntent.action == "Dodge" then decisions = decisions + 1 end
		if d.rival.phase == "windup" then threatFrames = threatFrames + 1 end
	end
end
print(string.format("decisiones de esquiva: %d | aceptadas por el motor: %d | rechazadas: %d | frames con windup rival: %d", decisions, startsAccepted, startsRefused, threatFrames))
