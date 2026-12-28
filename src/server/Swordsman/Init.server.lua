-- Init.server.lua
-- Punto de entrada del servidor. Crea el espadachín en la ARENA DE PRUEBAS
-- (no en el mundo de otros jugadores) y expone su control por RemoteEvents propios.
--
-- Estructura esperada en Studio:
--   Workspace.SwordsmanArena (Folder) -> aquí van el NPC espadachín y los enemigos de prueba
--   Workspace.SwordsmanArena.Swordsman (Model, con Humanoid y HumanoidRootPart)

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local Players = game:GetService("Players")

local Controller = require(script.Parent.SwordsmanController)

-- Remotes propios de esta experiencia (no tocan remotes del juego original).
local Remotes = Instance.new("Folder")
Remotes.Name = "SwordsmanRemotes"
Remotes.Parent = ReplicatedStorage

local function newRemote(class, name)
	local r = Instance.new(class)
	r.Name = name
	r.Parent = Remotes
	return r
end

local CommandEvent = newRemote("RemoteEvent", "Command")
local StateEvent = newRemote("RemoteEvent", "State")
local GetStateFn = newRemote("RemoteFunction", "GetState")

local arena = workspace:WaitForChild("SwordsmanArena")
local npc = arena:WaitForChild("Swordsman")
local ctrl = Controller.new(npc, arena, {
	styleId = "Equilibrado",
	personalityId = "Disciplinado",
	difficultyId = "Normal",
	reactionSpeed = 1.0,
})

local ALLOWED_MODES = { off = true, auto = true, paused = true, manual = true, shared = true }

-- Sólo el jugador dueño de la arena puede controlar al espadachín.
-- El dueño es el primer jugador que entra al servidor de pruebas.
local owner = nil
local function isOwner(player)
	return owner ~= nil and player == owner
end

CommandEvent.OnServerEvent:Connect(function(player, cmd, value)
	if not isOwner(player) then return end

	if cmd == "setMode" and ALLOWED_MODES[value] then
		ctrl.brain:setMode(value)
		if value == "off" then ctrl:Stop() else ctrl:Start() end
	elseif cmd == "setStyle" and typeof(value) == "string" then
		ctrl.brain:setStyle(value)
	elseif cmd == "setPersonality" and typeof(value) == "string" then
		ctrl.brain:setPersonality(value)
	elseif cmd == "setDifficulty" and typeof(value) == "string" then
		ctrl.brain:setDifficulty(value)
	elseif cmd == "setReactionSpeed" and typeof(value) == "number" then
		ctrl.brain:setReactionSpeed(value)
	elseif cmd == "setAllowed" and typeof(value) == "table" then
		ctrl.brain:setAllowed(value)
	elseif cmd == "playerInput" then
		ctrl.brain:notifyPlayerInput(os.clock())
	elseif cmd == "endFight" then
		local won = value == true
		ctrl.brain:endFight(won)
		ctrl:SaveMemory(player.UserId)
		ctrl:Stop()
	end

	StateEvent:FireClient(player, ctrl:GetPanelState())
end)

GetStateFn.OnServerInvoke = function(player)
	if not isOwner(player) then return nil end
	return ctrl:GetPanelState()
end

Players.PlayerAdded:Connect(function(player)
	if not owner then
		owner = player
		ctrl:LoadMemory(player.UserId)
	end
end)

-- Resultados de combate: tu sistema de combate dispara SwordsmanOutcome
-- (npcModel, tipo, acción, daño) para que la IA aprenda de lo que pasó de verdad.
-- Tipos: "hit" | "whiff" | "dodged" | "perfect_dodge" | "blocked" | "countered" | "hit_taken"
local outcomeEv = ServerStorage:FindFirstChild("SwordsmanOutcome")
if not outcomeEv then
	outcomeEv = Instance.new("BindableEvent")
	outcomeEv.Name = "SwordsmanOutcome"
	outcomeEv.Parent = ServerStorage
end
outcomeEv.Event:Connect(function(model, evType, action, damage, enemyId, kind)
	if model ~= npc then return end
	ctrl:OnOutcome(evType, action, damage, enemyId, kind)
end)

Players.PlayerRemoving:Connect(function(player)
	if owner == player then
		ctrl:SaveMemory(player.UserId)
		ctrl:Stop()
		owner = nil
	end
end)
