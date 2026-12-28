-- Sensors.lua
-- Construye el snapshot que consume Perception. Sólo lee datos del propio
-- NPC y de los enemigos de la arena de pruebas. No toca clientes ni remotos ajenos.
--
-- Los ataques enemigos se leen de atributos que TU sistema de combate escribe
-- en el modelo del enemigo:
--   Attacking (bool), AttackKind ("light"|"heavy"|"ult"),
--   AttackStartedAt (number, os.clock), AttackEta (number, segundos hasta impacto)
--   RecoveringUntil (number, os.clock)

local Players = game:GetService("Players")

local Sensors = {}

local function hrpOf(model)
	return model and model:FindFirstChild("HumanoidRootPart")
end

local function humanoidOf(model)
	return model and model:FindFirstChildOfClass("Humanoid")
end

-- arena: Folder/Model con los enemigos posibles (p. ej. workspace.TestArena).
-- self: Model del NPC espadachín.
function Sensors.Build(selfModel, arena, now, dt, opts)
	opts = opts or {}
	local hrp = hrpOf(selfModel)
	local hum = humanoidOf(selfModel)
	if not hrp or not hum then return nil end

	local enemies = {}
	for _, m in ipairs(arena:GetChildren()) do
		if m ~= selfModel and m:IsA("Model") then
			local eHrp, eHum = hrpOf(m), humanoidOf(m)
			if eHrp and eHum and eHum.Health > 0 then
				local attacking = m:GetAttribute("Attacking") == true
				table.insert(enemies, {
					id = m:GetDebugId(),
					model = m,
					pos = eHrp.Position,
					hp = eHum.Health,
					maxHp = eHum.MaxHealth,
					attack = attacking and {
						kind = m:GetAttribute("AttackKind") or "light",
						startedAt = m:GetAttribute("AttackStartedAt") or now,
						eta = m:GetAttribute("AttackEta") or 0.3,
					} or nil,
					recoveringUntil = m:GetAttribute("RecoveringUntil"),
				})
			end
		end
	end

	-- Obstáculos: cuenta partes sólidas cercanas y mira si hay pared detrás.
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { selfModel }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local back = -hrp.CFrame.LookVector
	local hit = workspace:Raycast(hrp.Position, back * 3, params)

	local nearby = 0
	local region = workspace:GetPartBoundsInRadius(hrp.Position, 6, params)
	if region then
		for _, p in ipairs(region) do
			local owner = p:FindFirstAncestorOfClass("Model")
			local isFighter = owner ~= nil and owner:FindFirstChildOfClass("Humanoid") ~= nil
			if p.CanCollide and not isFighter then nearby = nearby + 1 end
		end
	end

	return {
		time = now,
		dt = dt,
		self = {
			pos = hrp.Position,
			facing = hrp.CFrame.LookVector,
			hp = hum.Health,
			maxHp = hum.MaxHealth,
			stamina = selfModel:GetAttribute("Stamina") or 100,
			maxStamina = selfModel:GetAttribute("MaxStamina") or 100,
			ult = selfModel:GetAttribute("UltCharge") or 0,
		},
		enemies = enemies,
		walls = { nearbyCount = nearby, blockedBehind = hit ~= nil },
	}
end

return Sensors
