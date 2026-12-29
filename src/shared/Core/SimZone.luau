--!native
-- CAMBIO PROPIO (2026-12-28): la zona central del modo Crown, que RoWorld no tiene.
--   "hill"  Rey de la colina: desde OPEN_TICKS, quien tenga HOLD_SHARE de la zona suma tiempo; con
--           HOLD_TICKS gana. Al perderla el tiempo baja a la mitad de velocidad, no vuelve a cero.
-- La zona es un circulo (centro y radio) con ZONE_SHARE de la tierra del mapa. El centro es el lugar mas
-- cercano a toda la tierra, asi que no le queda comodo a nadie en particular. Se calcula del mapa: es el
-- mismo en el servidor y en cada jugador.
--   SimZone.area(map) -> { center, radius, tiles }      SimZone.attach(sim, mode)
--   SimZone.tick(sim)                                    cada paso, antes de mirar quien gano
local Defs = require("./Defs")
local Ev = require("./Ev")
local Zones = require("../Data/Zones") :: any

local readi32, readu8 = buffer.readi32, buffer.readu8

local SimZone = {}
SimZone.MODES = { hill = true }
SimZone.ZONE_SHARE = 0.02
SimZone.OPEN_TICKS = 6000
SimZone.HOLD_SHARE = 0.6
SimZone.HOLD_TICKS = 3000

local areas: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

--- El circulo de la zona en `map` y sus casillas de tierra.
function SimZone.area(map: any): any
	if areas[map] ~= nil then
		return areas[map]
	end
	local W, N = map.W, map.N
	local H = N // W
	local want = SimZone.ZONE_SHARE * map.contestable_count
	-- (ya calculado para los mapas del juego: buscarlo recorre toda la tierra)
	local known = Zones[string.match(tostring(map.id), "^(.-)@%d+$") or map.id]
	if known ~= nil then
		return SimZone._circle(map, math.floor(known.x * W), math.floor(known.y * H), want)
	end
	-- la tierra, resumida en bloques
	local step = math.max(4, W // 100)
	local bw, bh = math.ceil(W / step), math.ceil(H / step)
	local land = table.create(bw * bh, 0)
	local blocks = {}
	for t = 0, N - 1 do
		if map:is_contestable(t) then
			local b = (t // W // step) * bw + (t % W) // step + 1
			land[b] += 1
		end
	end
	for b, n in land do
		if n > 0 then
			table.insert(blocks, { ((b - 1) % bw + 0.5) * step, ((b - 1) // bw + 0.5) * step, n })
		end
	end
	local reach = math.sqrt(want / math.pi) / step
	local best, best_s = nil, math.huge
	for _, c in blocks do
		-- casi todo el circulo tiene que ser tierra
		local cx, cy = c[1] // step, c[2] // step
		local inside, full = 0, 0
		local r = math.ceil(reach)
		for y = cy - r, cy + r do
			for x = cx - r, cx + r do
				if (x - cx) ^ 2 + (y - cy) ^ 2 <= reach * reach then
					full += step * step
					if x >= 0 and y >= 0 and x < bw and y < bh then
						inside += land[y * bw + x + 1]
					end
				end
			end
		end
		if inside < full * 0.8 then
			continue
		end
		local s = 0
		for _, o in blocks do
			s += math.sqrt((o[1] - c[1]) ^ 2 + (o[2] - c[2]) ^ 2) * o[3]
		end
		if s < best_s then
			best, best_s = c, s
		end
	end
	best = best or blocks[1]
	return SimZone._circle(map, math.floor(best[1]), math.floor(best[2]), want)
end

--- El circulo con centro ahi que junta `want` casillas de tierra.
function SimZone._circle(map: any, cx: number, cy: number, want: number): any
	local W, H = map.W, map.N // map.W
	local radius = math.sqrt(want / math.pi)
	local tiles = {}
	while true do
		table.clear(tiles)
		local r = math.ceil(radius)
		for y = math.max(0, cy - r), math.min(H - 1, cy + r) do
			for x = math.max(0, cx - r), math.min(W - 1, cx + r) do
				if (x - cx) ^ 2 + (y - cy) ^ 2 <= radius * radius and map:is_contestable(y * W + x) then
					table.insert(tiles, y * W + x)
				end
			end
		end
		if #tiles >= want or radius > W then
			break
		end
		radius *= 1.04
	end
	local out = { center = cy * W + cx, radius = radius, tiles = tiles }
	areas[map] = out
	return out
end

function SimZone.attach(sim: any, mode: string)
	local area = SimZone.area(sim.map)
	local coast = {}
	for _, t in area.tiles do
		if sim.map:is_coastal(t) then
			table.insert(coast, t)
		end
	end
	sim.zone = {
		mode = mode,
		center = area.center,
		radius = area.radius,
		tiles = area.tiles,
		coast = coast,
		--- casillas de la zona de cada nacion, y las que siguen en juego (sin radiacion)
		count = {} :: { [number]: number },
		usable = #area.tiles,
		holder = 0,
		held = {} :: { [number]: number },
		open = false,
	}
end

--- Lo que la zona le suma al interes de atacar a `p` (SimAI).
function SimZone.pull(sim: any, p: number): number
	local z = sim.zone
	if z == nil or not z.open then
		return 1.0
	end
	if z.holder == p then
		return 2.5
	end
	return if (z.count[p] or 0) > 0 then 1.5 else 1.0
end

--- Quien esta por ganar por la colina no tiene la proteccion que las automaticas les dan a las personas.
function SimZone.hunted(sim: any, p: number): boolean
	local z = sim.zone
	return z ~= nil and z.holder == p
end

function SimZone.tick(sim: any)
	local z = sim.zone
	if z == nil or sim.tick % 10 ~= 0 then
		return
	end
	local owner, flags = sim.owner, sim.flags
	local count = {}
	local usable = 0
	for _, t in z.tiles do
		if bit32.band(readu8(flags, t), 1) == 0 then
			usable += 1
			local o = readi32(owner, t * 4)
			if o > 0 then
				count[o] = (count[o] or 0) + 1
			end
		end
	end
	z.count, z.usable = count, usable
	local age = sim.tick - sim.playing_since
	if age < SimZone.OPEN_TICKS then
		return
	end
	if not z.open then
		z.open = true
		sim:msg(-1, Defs.MSG_ALERT, "The Crown is open! Hold the centre to win")
	end
	-- con casi toda la zona radiactiva el reloj espera
	local holder = 0
	if usable >= #z.tiles * 0.3 then
		for id = 1, sim.owner_total do
			if
				(count[id] or 0) >= usable * SimZone.HOLD_SHARE
				and sim.o_alive[id] == 1
				and sim.o_kind[id] ~= Defs.KIND_TRIBE
			then
				holder = id
			end
		end
		for id, held in z.held do
			if id ~= holder then
				z.held[id] = if held > 5 then held - 5 else nil
			end
		end
		if holder ~= 0 then
			z.held[holder] = (z.held[holder] or 0) + 10
		end
	end
	if holder ~= z.holder then
		z.holder = holder
		if holder ~= 0 then
			sim:msg(-1, Defs.MSG_ALERT, sim.o_name[holder] .. " holds the Crown")
		end
	end
	sim:ev({ Ev.ZONE, holder, if holder ~= 0 then z.held[holder] else 0, sim.playing_since })
end

--- Quien ya sostuvo la colina lo suficiente, o 0.
function SimZone.winner(sim: any): number
	local z = sim.zone
	if z ~= nil and z.holder ~= 0 and (z.held[z.holder] or 0) >= SimZone.HOLD_TICKS then
		return z.holder
	end
	return 0
end

return SimZone
