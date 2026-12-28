-- Panel.client.lua
-- Panel de control en el cliente. Sólo envía comandos y muestra el estado.
-- No decide nada: toda la lógica de la IA vive en el servidor.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = ReplicatedStorage:WaitForChild("SwordsmanRemotes")
local Command = Remotes:WaitForChild("Command")
local State = Remotes:WaitForChild("State")
local GetState = Remotes:WaitForChild("GetState")

local Core = ReplicatedStorage.Shared.SwordsmanCore
local Styles = require(Core.Styles)
local Personality = require(Core.Personality)
local Config = require(Core.Config)

local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "SwordsmanPanel"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 360, 0, 520)
frame.Position = UDim2.new(1, -380, 0, 20)
frame.BackgroundColor3 = Color3.fromRGB(20, 22, 30)
frame.BorderSizePixel = 0
frame.Parent = gui
Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 10)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = frame
local pad = Instance.new("UIPadding", frame)
pad.PaddingTop = UDim.new(0, 10); pad.PaddingLeft = UDim.new(0, 10); pad.PaddingRight = UDim.new(0, 10)

local function label(text, order, size)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, size or 20)
	l.BackgroundTransparency = 1
	l.TextColor3 = Color3.fromRGB(230, 230, 240)
	l.Font = Enum.Font.GothamBold
	l.TextSize = 14
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextWrapped = true
	l.Text = text
	l.LayoutOrder = order
	l.Parent = frame
	return l
end

local function button(text, order, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(45, 50, 70)
	b.TextColor3 = Color3.fromRGB(240, 240, 250)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.Text = text
	b.LayoutOrder = order
	b.AutoButtonColor = true
	b.Parent = frame
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.Activated:Connect(onClick)
	return b
end

local title = label("⚔️ ESPADACHÍN AUTÓNOMO", 0, 24)
local status = label("Estado: —", 1)
local tone = label("", 2, 36)
tone.TextWrapped = true
tone.Font = Enum.Font.Gotham

local row = Instance.new("Frame")
row.Size = UDim2.new(1, 0, 0, 30)
row.BackgroundTransparency = 1
row.LayoutOrder = 3
row.Parent = frame
local rowLayout = Instance.new("UIListLayout")
rowLayout.FillDirection = Enum.FillDirection.Horizontal
rowLayout.Padding = UDim.new(0, 4)
rowLayout.Parent = row

local function smallBtn(text, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(0.5, -2, 1, 0)
	b.BackgroundColor3 = Color3.fromRGB(45, 50, 70)
	b.TextColor3 = Color3.fromRGB(240, 240, 250)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 12
	b.Text = text
	b.Parent = row
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.Activated:Connect(onClick)
end

smallBtn("INICIAR IA", function() Command:FireServer("setMode", "auto") end)
smallBtn("DETENER IA", function() Command:FireServer("setMode", "off") end)
smallBtn("PAUSAR", function() Command:FireServer("setMode", "paused") end)
smallBtn("REANUDAR", function() Command:FireServer("setMode", "auto") end)
smallBtn("CONTROL MANUAL", function() Command:FireServer("setMode", "manual") end)
smallBtn("COMPARTIDO", function() Command:FireServer("setMode", "shared") end)

-- Selectores: cada uno cicla por sus opciones.
local function cycler(prefix, options, current, order, cmd)
	local idx = 1
	for i, v in ipairs(options) do if v == current then idx = i end end
	local b = button(prefix .. ": " .. options[idx], order, function()
		idx = idx % #options + 1
		Command:FireServer(cmd, options[idx])
	end)
	return b
end

local styleButton = cycler("Estilo", Styles.Order, "Equilibrado", 4, "setStyle")
local personalityButton = cycler("Personalidad", Personality.Order, "Disciplinado", 5, "setPersonality")
local difficultyOptions = { "Facil", "Normal", "Dificil", "Pesadilla" }
local difficultyButton = cycler("Dificultad", difficultyOptions, "Normal", 6, "setDifficulty")

local speeds = { 0.5, 1, 1.5, 2 }
local speedIdx = 2
local speedBtn
speedBtn = button("Velocidad de reacción: x1", 7, function()
	speedIdx = speedIdx % #speeds + 1
	Command:FireServer("setReactionSpeed", speeds[speedIdx])
	speedBtn.Text = "Velocidad de reacción: x" .. speeds[speedIdx]
end)

-- Acciones permitidas: un botón por acción que se puede activar o desactivar.
local ALL_ACTIONS = { "LightAttack", "HeavyAttack", "Block", "Dodge", "Sidestep", "LockOn", "Jump", "Ultimate" }
local enabled = {}
for _, n in ipairs(ALL_ACTIONS) do enabled[n] = true end
local function sendAllowed()
	local list = {}
	for _, n in ipairs(ALL_ACTIONS) do if enabled[n] then table.insert(list, n) end end
	Command:FireServer("setAllowed", list)
end
local actionsRow = Instance.new("Frame")
actionsRow.Size = UDim2.new(1, 0, 0, 56)
actionsRow.BackgroundTransparency = 1
actionsRow.LayoutOrder = 8
actionsRow.Parent = frame
local grid = Instance.new("UIGridLayout")
grid.CellSize = UDim2.new(0.24, 0, 0, 26)
grid.CellPadding = UDim2.new(0.013, 0, 0, 4)
grid.Parent = actionsRow
for _, n in ipairs(ALL_ACTIONS) do
	local b = Instance.new("TextButton")
	b.BackgroundColor3 = Color3.fromRGB(45, 110, 70)
	b.TextColor3 = Color3.fromRGB(240, 240, 250)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.Text = n
	b.Parent = actionsRow
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 6)
	b.Activated:Connect(function()
		enabled[n] = not enabled[n]
		b.BackgroundColor3 = enabled[n] and Color3.fromRGB(45, 110, 70) or Color3.fromRGB(90, 40, 40)
		sendAllowed()
	end)
end

-- Control compartido: cualquier entrada tuya le cede el control a la IA un momento.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard or input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
		Command:FireServer("playerInput")
	end
end)

local logBox = label("Registro de decisiones:", 9, 18)
local log = Instance.new("TextLabel")
log.Size = UDim2.new(1, 0, 0, 170)
log.BackgroundColor3 = Color3.fromRGB(12, 13, 18)
log.TextColor3 = Color3.fromRGB(190, 200, 220)
log.Font = Enum.Font.Code
log.TextSize = 12
log.TextXAlignment = Enum.TextXAlignment.Left
log.TextYAlignment = Enum.TextYAlignment.Top
log.TextWrapped = true
log.Text = ""
log.LayoutOrder = 10
log.Parent = frame
Instance.new("UICorner", log).CornerRadius = UDim.new(0, 6)

local stats = label("Estadísticas: —", 11, 60)
stats.TextWrapped = true
stats.Font = Enum.Font.Gotham

local function render(s)
	if not s then return end
	status.Text = string.format("Modo: %s  ·  %s  ·  %s", s.mode, s.style, s.personality)
	tone.Text = "“" .. (s.personalityTone or "") .. "”"
	local lines = {}
	local start = math.max(1, #s.log - 9)
	for i = start, #s.log do
		table.insert(lines, s.log[i].text)
	end
	log.Text = table.concat(lines, "\n")
	local st = s.stats
	stats.Text = string.format("Victorias %d / Combates %d (%.0f%%)  ·  Daño dado %d · recibido %d",
		st.wins, st.fights, st.winRate * 100, st.damageDealt, st.damageTaken)
end

State.OnClientEvent:Connect(render)
task.spawn(function()
	render(GetState:InvokeServer())
end)
