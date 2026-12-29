--!native
-- CAMBIO PROPIO (2026-12-29): elegir una mejora de tres durante la partida (Data/Upgrades).
-- La oferta sale de la semilla, la nacion y la ronda. Una persona puede elegir sin apuro: la oferta queda
-- abierta hasta la siguiente; si no eligio, le toca la primera. Las automaticas eligen al momento.
-- Remontada: en las rondas del medio (en la ultima no alcanzarian las mejoras para ofrecer tres) eligen dos veces
-- todos menos el que va primero. Sin eso las mejoras agrandaban
-- al que ya ganaba (docs/propuesta.md).
--   SimUpgrades.attach(sim)  .tick(sim)  .pick(sim, id, slot)  .offer(sim, id, more)
local Defs = require("./Defs")
local Ev = require("./Ev")
local Data = require("../Data/Upgrades") :: any

local SimUpgrades = {}
SimUpgrades.FIELDS = { "growth", "cap", "speed", "loss", "guard", "trade", "cost", "explore" }

local function hash(a: number, b: number, c: number): number
	local h = (a * 73856093 + b * 19349663 + c * 83492791) % 2147483647
	return (h * 48271) % 2147483647
end

function SimUpgrades.attach(sim: any, seed: number)
	sim.up = { seed = seed % 1000003, round = 0, offer = {}, has = {}, again = {} }
	for _, f in SimUpgrades.FIELDS do
		sim["up_" .. f] = {}
	end
	sim.up_gold = {}
end

--- Tres distintas que `id` no tiene.
function SimUpgrades.roll(sim: any, id: number, round: number): { number }
	local has = sim.up.has[id] or {}
	local pool = {}
	for i, u in Data.LIST do
		if not has[i] and (round == 1 or not u.first) then
			table.insert(pool, i)
		end
	end
	local out = {}
	for k = 1, 3 do
		table.insert(out, table.remove(pool, hash(sim.up.seed + k * 7, id, round) % #pool + 1) :: number)
	end
	return out
end

local function give(sim: any, id: number, i: number)
	local u = Data.LIST[i]
	local has = sim.up.has[id] or {}
	sim.up.has[id] = has
	has[i] = true
	for _, f in SimUpgrades.FIELDS do
		if u[f] ~= nil then
			sim["up_" .. f][id] = u[f]
		end
	end
	if u.gold ~= nil then
		sim.up_gold[id] = u.gold
	end
	sim:ev({ Ev.UPGRADE, id, i })
end

function SimUpgrades.pick(sim: any, id: number, slot: number): boolean
	local offer = sim.up ~= nil and sim.up.offer[id] or nil
	if offer == nil or offer[slot] == nil then
		return false
	end
	sim.up.offer[id] = nil
	give(sim, id, offer[slot])
	if sim.up.again[id] then
		sim.up.again[id] = nil
		SimUpgrades.offer(sim, id, 1)
	end
	return true
end

--- Le ofrece tres a `id` (las automaticas eligen ahi mismo). `more`: 1 si es la segunda de una remontada.
function SimUpgrades.offer(sim: any, id: number, more: number)
	local up = sim.up
	local f = SimUpgrades.roll(sim, id, up.round + more * 10)
	f.more = more
	up.offer[id] = f
	if sim.o_kind[id] == Defs.KIND_HUMAN and sim.o_ai[id] == 0 and sim.o_left[id] == 0 and sim.o_bot[id] == 0 then
		sim:ev({ Ev.OFFER, id, up.round, f[1], f[2], f[3], more })
	else
		SimUpgrades.pick(sim, id, hash(up.seed, id, 97 * up.round + more) % 3 + 1)
	end
end

function SimUpgrades.tick(sim: any)
	local up = sim.up
	if up == nil then
		return
	end
	local at = Data.AT[up.round + 1]
	if at == nil or sim.tick - sim.playing_since < at then
		return
	end
	up.round += 1
	-- el que va primero: su tierra
	local top = 0
	for id = 1, sim.owner_total do
		if sim.o_alive[id] == 1 and sim.o_spawned[id] == 1 and sim.o_kind[id] ~= Defs.KIND_TRIBE then
			top = math.max(top, sim.o_tiles[id])
		end
	end
	for id = 1, sim.owner_total do
		if sim.o_alive[id] == 0 or sim.o_spawned[id] == 0 or sim.o_kind[id] == Defs.KIND_TRIBE then
			continue
		end
		-- (lo que quedo sin elegir: la primera, y la segunda si le tocaba)
		if SimUpgrades.pick(sim, id, 1) then
			SimUpgrades.pick(sim, id, 1)
		end
		up.offer[id], up.again[id] = nil, nil
		up.again[id] = if up.round > 1 and up.round < #Data.AT and sim.o_tiles[id] < top then true else nil
		SimUpgrades.offer(sim, id, 0)
	end
end

function SimUpgrades.rows(sim: any): { { number } }
	local out = {}
	for id = 1, sim.owner_total do
		for i in Data.LIST do
			if sim.up.has[id] ~= nil and sim.up.has[id][i] then
				table.insert(out, { id, i })
			end
		end
	end
	return out
end

--- (las ofertas abiertas, para quien se reconecta)
function SimUpgrades.offers(sim: any): { { number } }
	local out = {}
	for id = 1, sim.owner_total do
		local f = sim.up.offer[id]
		if f ~= nil then
			table.insert(out, { id, sim.up.round, f[1], f[2], f[3], f.more })
		end
	end
	return out
end

return SimUpgrades
