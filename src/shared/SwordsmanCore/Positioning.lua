-- Positioning.lua
-- Elige HACIA DÓNDE moverse. No usa movimientos predefinidos: muestrea posiciones
-- candidatas alrededor del espadachín y las puntúa según su situación.
--
-- Factores que puntúa una posición candidata:
--   * alcance efectivo: estar a la distancia en que el arma propia conecta.
--   * ángulo: colocarse frente al rival, o en su flanco si está orientado hacia otro lado.
--   * espacio: no acercarse a bordes de la arena ni quedar acorralado.
--   * amenaza: no terminar dentro del alcance de un golpe ya preparado.
--   * oportunidad: si el rival está en recuperación, acercarse a castigar.
--   * exploración: pequeña preferencia por zonas poco visitadas (no quedarse quieto).
--
-- Pura. Devuelve un punto objetivo {x, z} y un resumen del porqué.

local Config = require(script.Parent.Config)
local Weapons = require(script.Parent.Weapons)

local Positioning = {}

local ARENA = Config.Combat.arenaHalf
local EDGE_MARGIN = 3.0
local CANDIDATES = 16

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- Distancia y ángulo relativos de un punto p respecto a un rival.
local function geom(px, pz, rival)
	local dx, dz = rival.x - px, rival.z - pz
	local d = math.sqrt(dx * dx + dz * dz)
	return d, math.atan(dz, dx)
end

local function wrap(a)
	while a > math.pi do a = a - 2 * math.pi end
	while a < -math.pi do a = a + 2 * math.pi end
	return a
end

-- Puntúa una posición candidata. `ctx` lleva me, target, threats, punish, weapon, memory, style.
function Positioning.Score(ctx, px, pz)
	local w = Weapons.Get(ctx.me.weaponId)
	local target = ctx.target
	local s = 0
	local why = {}

	-- Bordes: penaliza puntos demasiado cerca del límite.
	local edgeDist = math.min(ARENA - math.abs(px), ARENA - math.abs(pz))
	if edgeDist < EDGE_MARGIN then
		s = s - (EDGE_MARGIN - edgeDist) * 1.5
		why[#why + 1] = "borde"
	end

	if target then
		local d, bearing = geom(px, pz, target)

		-- Alcance efectivo: la distancia ideal es la que el arma alcanza con margen.
		local ideal = w.reach * (ctx.style.desiredBand == "close" and 0.55 or (ctx.style.desiredBand == "far" and 0.95 or 0.75))
		local rangeErr = math.abs(d - ideal) / math.max(w.reach, 1)
		s = s + (1 - math.min(rangeErr, 1.5)) * 2.5
		if d > w.reach * 1.1 then why[#why + 1] = "fuera de alcance" end

		-- Ángulo: un ataque necesita que el rival esté delante. Si el rival mira hacia
		-- otra parte, el flanco es mejor que el frente.
		-- Ángulo entre la orientación del rival y la dirección hacia mí.
		-- 0 = me mira de frente; ±π = me da la espalda; ±π/2 = me mira de lado.
		local toMe = bearing + math.pi
		local rivalFacingMe = wrap(target.facing - toMe)
		local flank = math.abs(math.abs(rivalFacingMe) - math.pi / 2) < math.rad(45)
		if math.abs(rivalFacingMe) > math.rad(120) then
			s = s + 0.8     -- el rival me está dando la espalda
			why[#why + 1] = "espalda del rival"
		end
		if flank then s = s + 0.5 end

		-- Oportunidad: el rival recuperándose; si estoy en alcance, es un castigo.
		if ctx.punish and d <= w.reach * 1.1 then
			s = s + 2.0
			why[#why + 1] = "castigo"
		end

		-- Peligro: no quedarse dentro del alcance de un golpe ya en preparación,
		-- salvo que yo también pueda castigarlo.
		for _, t in ipairs(ctx.threats or {}) do
			local rd = geom(px, pz, t.rival)
			if t.rival and rd <= Weapons.Get(t.rival.weaponId).reach and (t.eta or 0) > 0.05 then
				s = s - 2.0
				why[#why + 1] = "dentro de golpe"
			end
		end
	end

	-- Estar en la misma zona que el rival, sin aprovechar nada, no es útil.
	if ctx.memory then
		local key = math.floor(px / 4) .. ":" .. math.floor(pz / 4)
		local visits = ctx.memory.visits and ctx.memory.visits[key] or 0
		s = s - math.min(visits, 6) * 0.1
	end

	return s, why
end

-- Muestrea candidatos en anillos alrededor de la posición actual y de la del rival.
-- Devuelve el mejor punto y su puntuación.
function Positioning.Choose(ctx)
	local me = ctx.me
	local best = { x = me.x, z = me.z, score = -math.huge, why = {} }
	local centers = { { x = me.x, z = me.z } }
	if ctx.target then centers[#centers + 1] = { x = ctx.target.x, z = ctx.target.z } end

	local w = Weapons.Get(me.weaponId)
	local radii = { 1.5, 3.0, math.max(3.0, w.reach * 0.6), w.reach * 0.9 }

	for _, c in ipairs(centers) do
		for _, r in ipairs(radii) do
			for i = 0, CANDIDATES - 1 do
				local a = (i / CANDIDATES) * 2 * math.pi
				local px = clamp(c.x + math.cos(a) * r, -ARENA, ARENA)
				local pz = clamp(c.z + math.sin(a) * r, -ARENA, ARENA)
				local s, why = Positioning.Score(ctx, px, pz)
				-- Ir a un sitio cuesta un poco: quedarse es una opción válida.
				s = s - (math.sqrt((px - me.x) ^ 2 + (pz - me.z) ^ 2) * 0.12)
				if s > best.score then best = { x = px, z = pz, score = s, why = why } end
			end
		end
	end

	-- Quedarse quieta: la posición actual, con su puntuación (sin coste de movimiento).
	local hs, hwhy = Positioning.Score(ctx, me.x, me.z)
	if hs >= best.score then best = { x = me.x, z = me.z, score = hs, why = hwhy } end

	best.stay = (best.x == me.x and best.z == me.z)
	return best
end

return Positioning
