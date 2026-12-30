--!strict
-- CAMBIO PROPIO (2026-12-29): en nivel 3 una ciudad, un puerto o una fabrica se vuelve "super". En RoWorld subir de nivel
-- cuesta y rinde lo mismo que construir otra: nunca convenia. Una de cada tipo por jugador. No hay botones nuevos: decide el lugar.
-- Se juega en Competitive y en Double Gold (GameModes, `specials`).
--   fortress   ciudad en altura o montania: defiende la tierra de alrededor como un puesto de defensa
--   market     ciudad en el llano: cada tren que para ahi paga la mitad mas
--   shipyard   puerto: sus barcos de guerra salen ya veteranos (+1)
--   superfactory  fabrica: los trenes que salen de ahi cobran el doble
local Specials = {}

Specials.LEVEL = 3
Specials.ORDER = { "fortress", "market", "shipyard", "superfactory" } -- (viajan por numero: las nuevas, al final)
Specials.MARKET_MULT = 1.5
Specials.SHIPYARD_VET = 1
Specials.FACTORY_MULT = 2
Specials.INFO = {
	fortress = { name = "Super City (Fortress)", text = "Defends the land around it like a defense post." },
	market = { name = "Super City (Market)", text = "Trains that stop here pay 50% more." },
	shipyard = { name = "Super Port", text = "Warships built here start as veterans." },
	superfactory = { name = "Super Factory", text = "Its trains earn double." },
}

--- Lo que seria una estructura de tipo `kind` (0 ciudad, 1 puerto, 2 fabrica: Defs.S_*) sobre el terreno `terrain`
--- (Defs.T_*) al llegar al nivel; nil si ese tipo no tiene.
function Specials.kind(Defs: any, kind: number, terrain: number): string?
	if kind == Defs.S_PORT then
		return "shipyard"
	elseif kind == Defs.S_FACTORY then
		return "superfactory"
	elseif kind == Defs.S_CITY then
		return if terrain == Defs.T_HIGHLAND or terrain == Defs.T_MOUNTAIN then "fortress" else "market"
	end
	return nil
end

--- La especialidad de la estructura `s` del mapa `map` ahora (nil: todavia no).
function Specials.of(Defs: any, map: any, s: any): string?
	if (s.level or 1) < Specials.LEVEL then
		return nil
	end
	return Specials.kind(Defs, s.kind, buffer.readu8(map.terrain, s.tile))
end

return Specials
