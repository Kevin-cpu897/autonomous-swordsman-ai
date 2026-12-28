-- ActionAdapter.lua
-- Traduce las intenciones de la IA a acciones del juego. NO simula teclas ni
-- toca clientes. Dispara un BindableEvent en el servidor, que tu sistema de
-- combate escucha. Así la IA usa exactamente las mismas reglas que un jugador
-- (cooldowns, coste de energía, animaciones) y se queda separada del resto.
--
-- Contrato para tu juego (en tu propio combate):
--   local ev = ServerStorage.SwordsmanActions  -- BindableEvent
--   ev.Event:Connect(function(npcModel, actionName) ... end)
-- actionName: "LightAttack" | "HeavyAttack" | "Block" | "Dodge" | "Sidestep"
--             | "LockOn" | "Jump" | "Ultimate"

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage.Shared.SwordsmanCore.Config)

local ActionAdapter = {}
ActionAdapter.__index = ActionAdapter

local function getEvent()
	local ev = ServerStorage:FindFirstChild("SwordsmanActions")
	if not ev then
		ev = Instance.new("BindableEvent")
		ev.Name = "SwordsmanActions"
		ev.Parent = ServerStorage
	end
	return ev
end

function ActionAdapter.new(npcModel)
	local self = setmetatable({}, ActionAdapter)
	self.npc = npcModel
	self.event = getEvent()
	self.lastFired = {}
	return self
end

-- Dispara una acción si está en la lista de inputs válidos. Devuelve true si se envió.
function ActionAdapter:Perform(actionName)
	if not Config.Actions[actionName] or actionName == "Wait" then return false end
	self.event:Fire(self.npc, actionName)
	self.lastFired[actionName] = os.clock()
	return true
end

return ActionAdapter
