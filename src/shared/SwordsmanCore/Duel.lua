-- Duel.lua
-- Partida completa entre el espadachín y un rival: motor + cerebro + puente.
-- Sirve para la simulación de entrenamiento (sin Roblox) y para que la capa de
-- servidor use exactamente la misma lógica. El rival puede ser otra IA
-- (Brain) o un "dummy" con comportamiento fijo para pruebas.

local Combat = require(script.Parent.Combat)
local Brain = require(script.Parent.Brain)
local Bridge = require(script.Parent.Bridge)
local Config = require(script.Parent.Config)
local Weapons = require(script.Parent.Weapons)

local Duel = {}
Duel.__index = Duel

-- opts = { seed, myWeapon, rivalWeapon, brainOpts, rivalBrain (opcional), dt }
function Duel.new(opts)
	opts = opts or {}
	local self = setmetatable({}, Duel)
	self.combat = Combat.new(opts.seed or 1)
	self.me = self.combat:add(Combat.newFighter({ id = "IA", x = -4, z = 0, facing = 0, weapon = opts.myWeapon or "Espada" }))
	self.rival = self.combat:add(Combat.newFighter({ id = "R", x = 4, z = 0, facing = math.pi, weapon = opts.rivalWeapon or "Espada" }))
	self.brain = Brain.new(opts.brainOpts or {})
	self.brain.weaponId = opts.myWeapon or "Espada"
	self.brain.rng = function() return self.combat:rand() end
	-- La IA consulta la misma regla de disponibilidad que aplica el motor.
	self.brain.canStartFn = function(_, name)
		return self.combat:canStart(self.me, name)
	end
	self.brain:setMode("auto")
	self.bridge = Bridge.new(self.combat, self.brain, "IA")
	self.rivalBrain = opts.rivalBrain
	if self.rivalBrain then
		self.rivalBrain.weaponId = opts.rivalWeapon or "Espada"
		self.rivalBrain.rng = function() return self.combat:rand() end
		self.rivalBrain:setMode("auto")
	end
	self.dt = opts.dt or 0.02
	self.elapsed = 0
	self.ended = false
	self.winner = nil
	self.lastIntent = nil
	self.eventLog = {}
	return self
end

local function observeAll(self, who)
	local rivals = {}
	for _, o in ipairs(self.combat:others(self.combat:get(who))) do
		table.insert(rivals, self.combat:observe(o.id))
	end
	return { me = self.combat:observe(who), rivals = rivals, arenaHalf = Config.Combat.arenaHalf, dt = self.dt }
end

-- Aplica una intención a un luchador (acción + movimiento).
local function applyIntent(self, f, intent)
	if not intent then return end
	if intent.action and intent.action ~= "Wait" then
		local ok = self.combat:startAction(f, intent.action)
		if ok and f.id == "IA" then
			self.bridge:NoteDefense(intent.action)
			self.brain:markUsed(intent.action, self.elapsed)
		elseif f.id == "IA" then
			self.brain.pendingCommit = nil
		end
	end
	local rivalTarget = nil
	for _, o in ipairs(self.combat:others(f)) do rivalTarget = o; break end
	if intent.movement and rivalTarget then
		local dx, dz = rivalTarget.x - f.x, rivalTarget.z - f.z
		local len = math.sqrt(dx * dx + dz * dz)
		local tx, tz = dx, dz
		if intent.movement.kind == "Retreat" then tx, tz = -dx, -dz end
		if intent.movement.kind == "Circle" then tx, tz = -dz, dx end
		if intent.movement.kind == "Hold" then tx, tz = 0, 0 end
		if intent.movement.kind == "Advance" then tx, tz = dx, dz end
		self.combat:moveFighter(f, self.dt, { speed = intent.movement.speed, dx = tx, dz = tz }, math.atan(dz, dx))
	elseif rivalTarget then
		local dx, dz = rivalTarget.x - f.x, rivalTarget.z - f.z
		self.combat:moveFighter(f, self.dt, nil, math.atan(dz, dx))
	end
end

-- Un paso de simulación de dt segundos.
function Duel:Step()
	if self.ended then return end
	self.elapsed = self.elapsed + self.dt

	-- Intenciones de la IA.
	local intent = self.brain:tick(observeAll(self, "IA"), self.elapsed)
	self.lastIntent = intent
	applyIntent(self, self.me, intent)

	-- Intenciones del rival (IA propia o dummy que sólo ataca de vez en cuando).
	if self.rivalBrain then
		local ri = self.rivalBrain:tick(observeAll(self, "R"), self.elapsed)
		applyIntent(self, self.rival, ri)
	else
		if self.combat:rand() < 0.015 then
			self.combat:startAction(self.rival, "LightAttack")
		end
		local dx, dz = self.me.x - self.rival.x, self.me.z - self.rival.z
		self.combat:moveFighter(self.rival, self.dt, { speed = 2.5, dx = dx, dz = dz }, math.atan(dz, dx))
	end

	self.combat:step(self.dt)
	-- step reinicia los eventos; los acumulamos aquí para diagnóstico y estadísticas.
	for _, e in ipairs(self.combat.events) do table.insert(self.eventLog, e) end
	self.bridge:Process()

	if self.me.dead or self.rival.dead or self.elapsed >= Config.Combat.roundTime then
		self.ended = true
		if self.me.dead then self.winner = "R"
		elseif self.rival.dead then self.winner = "IA"
		else self.winner = (self.me.hp >= self.rival.hp) and "IA" or "R" end
	end
end

-- Corre hasta el final o hasta maxSeconds.
function Duel:Run(maxSeconds)
	maxSeconds = maxSeconds or Config.Combat.roundTime + 5
	while not self.ended and self.elapsed < maxSeconds do self:Step() end
	return self.winner
end

-- Cierra el duelo: aprende del resultado.
function Duel:Finish()
	local won = self.winner == "IA"
	return self.brain:endFight(won)
end

return Duel
