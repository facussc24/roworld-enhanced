--!strict
-- CAMBIO PROPIO (2026-12-28): los modos de partida de Conquistia, para el menu y las salas publicas.
-- `zone` es lo que recibe Sim junto con el id (cfg.game_mode; cfg.zone: Core/SimZone, y en Core/Sim oro doble y bombas que hunden).
-- Gold Rush, Castles y Storm se probaron y se sacaron el 2026-12-29: los numeros quedaron en docs/propuesta.md.
local GameModes = {}

GameModes.DEFAULT = "classic"
GameModes.LIST = {
	-- `plain` (2026-12-29, a pedido): lo justo para el que empieza. Las tres bombas, los edificios de siempre y el barco;
	-- sin mejoras para elegir, coalicion ni armas extra. Queda el premio por conquistar una region (se muestra al
	-- acercarse: UI/RegionCard)
	{ id = "classic", name = "Classic", plain = true, blurb = "Hold 80% of the land. From 15:00 the goal drops every minute." },
	{ id = "competitive", name = "Competitive", specials = true, blurb = "Level 3 cities, ports and factories can turn super. Bots fill empty seats." },
	{ id = "double", name = "Double Gold", zone = "double", specials = true, blurb = "Twice the gold for everyone, and a level 3 city, port or factory turns super." },
	{ id = "sink", name = "Sinking Bombs", zone = "sink", blurb = "Bombs sink the land. Nobody can take a crater back, ever." },
	{ id = "crown", name = "Crown", zone = "hill", blurb = "At 10:00 the centre opens. Hold it for 5 minutes and you win." },
}

--- Tiene cartel propio (Classic no: es lo que ya se espera).
function GameModes.special(id: any): boolean
	return GameModes.get(id).id ~= GameModes.DEFAULT
end

function GameModes.get(id: any): any
	for _, m in GameModes.LIST do
		if m.id == id then
			return m
		end
	end
	return GameModes.LIST[1]
end

-- Menu actions are separate from the rulesets. Both casual queues use Classic.
GameModes.MENU = {
	{ id = "classic", name = "Solo" },
	{ id = "multiplayer", name = "Multiplayer" },
	{ id = "competitive", name = "Competitive" },
}

function GameModes.of_lobby(lobby_id: any, lobby_mode: any): string
	if type(lobby_id) == "string" and lobby_mode == "world" then
		return "competitive"
	end
	return GameModes.DEFAULT
end

return GameModes
