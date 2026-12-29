--!strict
-- CAMBIO PROPIO (2026-12-29): el rango del comandante. Sube solo con las estrellas GANADAS jugando
-- (stars_earned: gastarlas no lo baja y comprar no lo sube). No da nada en la partida.
-- Una partida publica paga unas 1.000 (Data/Stars): los primeros rangos caen en las primeras partidas,
-- porque 28 de cada 100 jugadores no empezaban la segunda (medido por RoWorld: client/UI/NextMatch).
local Ranks = {}
Ranks.LIST = {
	{ "Recruit", 0 }, { "Scout", 250 }, { "Sergeant", 800 }, { "Lieutenant", 2000 }, { "Captain", 4000 },
	{ "Major", 8000 }, { "Colonel", 15000 }, { "Brigadier", 28000 }, { "Marshal", 50000 }, { "Warlord", 85000 },
	{ "Emperor", 140000 }, { "Legend", 250000 },
}

--- (numero, nombre, avance 0..1 al siguiente, estrellas que faltan, nombre del siguiente o nil)
function Ranks.of(earned: number): (number, string, number, number, string?)
	local i = 1
	for k, r in Ranks.LIST do
		if earned >= (r[2] :: number) then
			i = k
		end
	end
	local me, nx = Ranks.LIST[i], Ranks.LIST[i + 1]
	if nx == nil then
		return i, me[1] :: string, 1, 0, nil
	end
	local a, b = me[2] :: number, nx[2] :: number
	return i, me[1] :: string, (earned - a) / (b - a), b - earned, nx[1] :: string
end

return Ranks
