-- SwordsmanController.lua
-- Corre en el SERVIDOR. Une Sensors → Brain → ActionAdapter en un bucle,
-- y expone la API que usa el panel (cliente) a través de RemoteFunction/RemoteEvent
-- propios de esta experiencia. No lee ni escribe en nada de otros jugadores.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")

local Core = ReplicatedStorage.Shared.SwordsmanCore
local Brain = require(Core.Brain)
local Narrator = require(Core.Narrator)
local Sensors = require(script.Parent.Sensors)
local ActionAdapter = require(script.Parent.ActionAdapter)

local MEMORY_STORE = DataStoreService:GetDataStore("SwordsmanMemory_v1")

local Controller = {}
Controller.__index = Controller

-- npc: Model con HumanoidRootPart y Humanoid.
-- arena: Folder con los enemigos de prueba (entorno autorizado).
function Controller.new(npc, arena, opts)
	opts = opts or {}
	local self = setmetatable({}, Controller)
	self.npc = npc
	self.arena = arena
	self.adapter = ActionAdapter.new(npc)
	self.brain = Brain.new({
		styleId = opts.styleId,
		personalityId = opts.personalityId,
		difficultyId = opts.difficultyId,
		reactionSpeed = opts.reactionSpeed,
		memory = opts.memory,
	})
	self.lastNow = os.clock()
	self.conn = nil
	self.busy = false
	return self
end

function Controller:LoadMemory(userId)
	local ok, data = pcall(function()
		return MEMORY_STORE:GetAsync("u_" .. tostring(userId))
	end)
	if ok and data then
		self.brain.memory = require(ReplicatedStorage.Shared.SwordsmanCore.Memory).Deserialize(data)
	end
end

function Controller:SaveMemory(userId)
	local data = self.brain.memory:Serialize()
	pcall(function()
		MEMORY_STORE:SetAsync("u_" .. tostring(userId), data)
	end)
end

function Controller:Start()
	if self.conn then return end
	self.conn = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local dt = now - self.lastNow
		self.lastNow = now

		local snap = Sensors.Build(self.npc, self.arena, now, dt)
		if not snap then return end

		local intent = self.brain:tick(snap, now)
		if intent and intent.action and intent.action ~= "Wait" then
			if self.adapter:Perform(intent.action) then
				self.brain:markUsed(intent.action, now)
			end
		end
	end)
end

function Controller:Stop()
	if self.conn then self.conn:Disconnect(); self.conn = nil end
end

-- Reenvía un resultado de combate al cerebro (aprendizaje real).
function Controller:OnOutcome(evType, action, damage, enemyId, kind)
	self.brain:onEvent({
		type = evType, action = action, damage = damage or 0,
		enemyId = enemyId, kind = kind, time = os.clock(),
		ctx = nil,
	})
end

-- Estado para el panel (sólo datos, sin referencias de Roblox).
function Controller:GetPanelState()
	return {
		mode = self.brain.mode,
		style = self.brain.styleId,
		personality = self.brain.personalityId,
		difficulty = self.brain.difficultyId,
		reactionSpeed = self.brain.reactionSpeed,
		stats = self.brain:getStats(),
		log = self.brain.log,
		personalityTone = self.brain:personality().tone,
	}
end

return Controller
