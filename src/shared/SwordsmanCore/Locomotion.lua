-- Locomotion.lua
-- Convierte un punto objetivo en una entrada de movimiento para el personaje.
-- Decide el tipo de paso (caminar, correr, retroceder, lateral, quieta) según
-- la relación entre el destino y el rival, y no sólo la distancia.
--
-- Pura. Devuelve { kind, dx, dz, speed, sprint, facingTarget }.
-- La capa de Roblox traduce esto a Humanoid:Move() y a la orientación.

local Config = require(script.Parent.Config)

local Locomotion = {}

local WALK = 4.5
local RUN = 7.5
local BACK = 3.8
local STRAFE = 4.0
local ARRIVE = 0.35     -- por debajo de esta distancia se considera llegada

local function norm(dx, dz)
	local l = math.sqrt(dx * dx + dz * dz)
	if l < 1e-6 then return 0, 0, 0 end
	return dx / l, dz / l, l
end

-- me: observe(self). goal: {x, z}. target: observe(rival) o nil.
-- wantRush: si la IA quiere llegar rápido (persecución o escape).
function Locomotion.Plan(me, goal, target, wantRush)
	local gx, gz = goal.x - me.x, goal.z - me.z
	local ux, uz, dist = norm(gx, gz)

	-- Quieta: ya está donde quiere estar.
	if dist < ARRIVE then
		local facing = target and math.atan(target.z - me.z, target.x - me.x) or me.facing
		return { kind = "Hold", dx = 0, dz = 0, speed = 0, sprint = false, facingTarget = facing }
	end

	-- Sin rival: se desplaza hacia el objetivo (exploración) de frente.
	if not target then
		local sprint = wantRush and dist > 4
		return {
			kind = sprint and "Run" or "Walk", dx = ux, dz = uz,
			speed = sprint and RUN or WALK, sprint = sprint,
			facingTarget = math.atan(uz, ux),
		}
	end

	-- Con rival: el movimiento se mide respecto a la dirección en que mira.
	local rx, rz = target.x - me.x, target.z - me.z
	local rux, ruz, rdist = norm(rx, rz)
	-- Componente del destino hacia el rival (positiva = acercarse) y lateral.
	local along = ux * rux + uz * ruz
	local lateral = ux * (-ruz) + uz * rux

	local kind, speed, sprint
	if along > 0.5 then
		-- Acercarse de frente.
		sprint = wantRush and dist > 3
		kind = sprint and "Run" or "Walk"
		speed = sprint and RUN or WALK
	elseif along < -0.5 then
		-- Alejarse: retroceder mirando al rival, no dándole la espalda.
		kind = "Retreat"
		speed = BACK
		sprint = false
	else
		-- Movimiento lateral: rodear al rival.
		kind = "Strafe"
		speed = STRAFE
		sprint = false
	end

	return {
		kind = kind, dx = ux, dz = uz, speed = speed, sprint = sprint,
		-- Mientras camina hacia atrás o de lado, mira siempre al rival.
		facingTarget = math.atan(rz, rx),
		lateral = lateral, along = along,
		keepFacing = (kind == "Retreat" or kind == "Strafe"),
		dist = rdist,
	}
end

return Locomotion
