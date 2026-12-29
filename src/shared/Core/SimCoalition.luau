--!native
-- CAMBIO PROPIO (2026-12-29): la coalicion. Cuando una nacion se escapa (FROM_SHARE de la tierra y LEAD veces la
-- segunda), atacarla cuesta menos y avanza mas rapido para todos los demas, hasta que baja de END_SHARE. Se anuncia
-- a todos. Es una ayuda a la vista para los que van atras; no cambia nada para quien no se escapo.
--   SimCoalition.tick(sim)   una vez por segundo (Ev.COALITION); sim.coalition = nacion contra la que es, o 0
local Defs = require("./Defs")
local Ev = require("./Ev")

local SimCoalition = {}
SimCoalition.FROM_TICKS = 3000
SimCoalition.FROM_SHARE = 0.1
SimCoalition.END_SHARE = 0.08
SimCoalition.LEAD = 1.25
--- Lo que pierde y lo que tarda quien la ataca, contra lo normal.
SimCoalition.LOSS = 0.65
SimCoalition.TIME = 0.7
--- Cuanto mas la buscan las automaticas.
SimCoalition.PULL = 1.8

function SimCoalition.tick(sim: any)
	if sim.coalition == nil or sim.tick % 10 ~= 0 or sim.team_mode then
		return
	end
	local first, a, b = 0, 0, 0
	for id = 1, sim.owner_total do
		if sim.o_alive[id] == 1 and sim.o_kind[id] ~= Defs.KIND_TRIBE then
			local n = sim.o_tiles[id]
			if n > a then
				first, a, b = id, n, a
			elseif n > b then
				b = n
			end
		end
	end
	local land = math.max(sim.map.contestable_count - sim.fallout_count, 1)
	local was = sim.coalition
	local now = 0
	if was > 0 and was == first and a / land >= SimCoalition.END_SHARE then
		now = was
	elseif
		sim.tick - sim.playing_since >= SimCoalition.FROM_TICKS
		and a / land >= SimCoalition.FROM_SHARE
		and a >= b * SimCoalition.LEAD
	then
		now = first
	end
	if now ~= was then
		sim.coalition = now
		sim:ev({ Ev.COALITION, now })
	end
end

return SimCoalition
