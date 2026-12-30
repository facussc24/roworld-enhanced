--!native
-- CAMBIO PROPIO (2026-12-29): regiones con nombre (Data/Regions). Quien tiene HOLD_SHARE de la tierra de una
-- region la domina y cobra GOLD por segundo hasta que baja de LOSE_SHARE. El premio es fijo, igual para el
-- grande y para el chico: a un pais chico con una sola region le pesa mas.
-- El mismo contador corre en el Sim y en el espejo del cliente (GameState): por la red solo viaja quien domina.
--   SimRegions.new(map) -> contador { list = { {name, total, x, y} }, holder = { [n]: id } }
--   :move(t, old, new)   una casilla cambio de dueño        :recount(owner)   de cero
--   :share(n, id)        parte de la region n que tiene id  :at(t)            region de una casilla (0: ninguna)
--   SimRegions.tick(sim) una vez por segundo: quien domina cada una (Ev.REGION)
local Defs = require("./Defs")
local Ev = require("./Ev")
local Coop = require("../Net/Coop") :: any
local Data = require("../Data/Regions") :: any

local readu8, writeu8 = buffer.readu8, buffer.writeu8
local readi32, writei32 = buffer.readi32, buffer.writei32

local SimRegions = {}
SimRegions.__index = SimRegions
SimRegions.BLOCK = 8
SimRegions.HOLD_SHARE = 0.4
SimRegions.LOSE_SHARE = 0.3
--- La primera region paga GOLD por segundo y cada una mas, GOLD_MORE: la primera cambia una partida chica y las
--- demas no agrandan solas al que ya gana (con 1.000 cada una el primero juntaba siete y nadie lo alcanzaba).
SimRegions.GOLD = 1000
SimRegions.GOLD_MORE = 100
local OWNERS = 1024 -- (ids por region en el contador)

local layouts: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any

--- Bloques de 8 x 8 casillas -> region, y la tierra y el medio de cada una. Sale solo del mapa.
function SimRegions.layout(map: any): any
	local L = layouts[map]
	if L ~= nil then
		return L
	end
	local W, H = map.W, map.N // map.W
	local B = SimRegions.BLOCK
	local bw, bh = math.ceil(W / B), math.ceil(H / B)
	local list, seeds = {}, {}
	local def = Data[string.match(tostring(map.id), "^(.-)@%d+$") or map.id]
	if def ~= nil then
		local at = {}
		for _, nd in map:load_nations() do
			if nd.x ~= nil and nd.y ~= nil and (nd.x > 0 or nd.y > 0) then
				at[nd.name] = nd
			end
		end
		for n, r in def do
			for k = 2, #r do
				local p = r[k]
				if type(p) == "table" then
					table.insert(seeds, { p[1] * W, p[2] * H, n })
				elseif at[p] ~= nil then
					table.insert(seeds, { at[p].x, at[p].y, n })
				end
			end
			list[n] = { name = r[1], total = 0, x = 0, y = 0 }
		end
	end
	local grid = buffer.create(bw * bh)
	local near = {}
	for by = 0, bh - 1 do
		Coop.check()
		for bx = 0, bw - 1 do
			local cx, cy = (bx + 0.5) * B, (by + 0.5) * B
			local best, bd = 0, math.huge
			for _, s in seeds do
				local dx, dy = s[1] - cx, s[2] - cy
				local d = dx * dx + dy * dy
				if d < bd then
					best, bd = s[3], d
				end
			end
			writeu8(grid, by * bw + bx, best)
		end
	end
	local sx, sy = table.create(#list, 0), table.create(#list, 0)
	local land = {} -- bloque -> casillas de tierra
	for k = 0, map.land_count - 1 do
		if k % 65536 == 0 then
			Coop.check()
		end
		local t = readi32(map.land_list, k * 4)
		local x = t % W
		local b = (t // W // B) * bw + x // B
		local n = readu8(grid, b)
		if n > 0 then
			list[n].total += 1
			sx[n] += x
			sy[n] += t // W
			land[b] = (land[b] or 0) + 1
		end
	end
	-- el cartel: el bloque lleno de tierra mas cercano al medio
	for b, c in land do
		local n = readu8(grid, b)
		if c >= B * B * 0.9 then
			local x, y = (b % bw + 0.5) * B, (b // bw + 0.5) * B
			local d = (x - sx[n] / list[n].total) ^ 2 + (y - sy[n] / list[n].total) ^ 2
			if near[n] == nil or d < near[n] or (d == near[n] and b < list[n].b) then
				near[n] = d
				list[n].x, list[n].y, list[n].b = x, y, b
			end
		end
	end
	L = { W = W, bw = bw, grid = grid, list = list }
	layouts[map] = L
	return L
end

function SimRegions.new(map: any): any
	local L = SimRegions.layout(map)
	if #L.list == 0 then
		return nil
	end
	return setmetatable({
		W = L.W,
		bw = L.bw,
		grid = L.grid,
		list = L.list,
		counts = buffer.create((#L.list + 1) * OWNERS * 4),
		holder = table.create(#L.list, 0),
	}, SimRegions)
end

function SimRegions.at(self: any, t: number): number
	return readu8(self.grid, (t // self.W // 8) * self.bw + t % self.W // 8)
end

function SimRegions.move(self: any, t: number, old: number, nw: number)
	local W = self.W
	local n = readu8(self.grid, (t // W // 8) * self.bw + t % W // 8) * OWNERS
	local c = self.counts
	if old > 0 then
		local p = (n + old) * 4
		writei32(c, p, readi32(c, p) - 1)
	end
	if nw > 0 then
		local p = (n + nw) * 4
		writei32(c, p, readi32(c, p) + 1)
	end
end

function SimRegions.recount(self: any, owner: buffer)
	buffer.fill(self.counts, 0, 0)
	for t = 0, buffer.len(owner) // 4 - 1 do
		if t % 65536 == 0 then
			Coop.check()
		end
		local o = readi32(owner, t * 4)
		if o > 0 then
			self:move(t, 0, o)
		end
	end
end

function SimRegions.share(self: any, n: number, id: number): number
	if n < 1 or id < 1 then
		return 0
	end
	return readi32(self.counts, (n * OWNERS + id) * 4) / math.max(self.list[n].total, 1)
end

--- Cuantas domina `id`.
function SimRegions.held(self: any, id: number): number
	local k = 0
	for _, h in self.holder do
		if h == id then
			k += 1
		end
	end
	return k
end

function SimRegions.tick(sim: any)
	local rg = sim.regions
	if rg == nil or sim.tick % 10 ~= 0 then
		return
	end
	for n, r in rg.list do
		Coop.check()
		local was = rg.holder[n]
		local now = 0
		if was > 0 and sim.o_alive[was] == 1 and rg:share(n, was) >= SimRegions.LOSE_SHARE then
			now = was
		else
			for id = 1, sim.owner_total do
				if
					sim.o_alive[id] == 1
					and sim.o_kind[id] ~= Defs.KIND_TRIBE
					and rg:share(n, id) >= SimRegions.HOLD_SHARE
				then
					now = id
					break
				end
			end
		end
		if now ~= was then
			rg.holder[n] = now
			sim:ev({ Ev.REGION, n, now })
		end
	end
	local held = {}
	for _, h in rg.holder do
		if h > 0 then
			held[h] = (held[h] or 0) + 1
		end
	end
	sim.region_held = held
end

--- Oro por segundo por dominar `n` regiones.
function SimRegions.pay(n: number?): number
	return if n == nil or n <= 0 then 0 else SimRegions.GOLD + SimRegions.GOLD_MORE * (n - 1)
end

--- Lo que le suma a las automaticas atacar a `p`: cuantas mas regiones domina, mas lo buscan todos (como harian
--- personas), y tambien si a `id` le falta poco para una region donde `p` tiene tierra.
function SimRegions.pull(sim: any, id: number, p: number): number
	local rg = sim.regions
	if rg == nil then
		return 1.0
	end
	local k = 1.0 + math.min(0.25 * (sim.region_held[p] or 0), 1.5)
	for n, h in rg.holder do
		if h ~= id and rg:share(n, id) >= 0.25 and rg:share(n, p) >= 0.05 then
			return k * 1.2
		end
	end
	return k
end

return SimRegions
