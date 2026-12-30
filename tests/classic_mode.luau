--!nocheck
-- CAMBIO PROPIO: Classic es lo justo; Competitive suma coalicion y armas extra.
require("./prelude")
local WorldMap = require("../src/shared/Core/WorldMap")
local Sim = require("../src/shared/Core/Sim")
local GameState = require("../src/shared/Core/GameState")
local GameModes = require("../src/shared/Data/GameModes")
local Defs = require("../src/shared/Core/Defs")
local fails = 0
local function expect(c, w)
	if c then print("  ok   " .. w) else fails += 1 print("FAIL " .. w) end
end
local map = WorldMap.shared()
local function nuevo(modo)
	local s = Sim.new(map, { seed = 3, max_humans = 2, tribes = 0, nations = false, spawn_ticks = 20, game_mode = modo, zone = if modo then GameModes.get(modo).zone else nil })
	local id = s:add_human("k", "P")
	s:set_unlocks(id, Defs.UNLOCK_FAIR_ALL)
	for _ = 1, 40 do s:step() end
	return s, id
end
local c, id = nuevo("classic")
expect(c.regions ~= nil and c.coalition == nil and c.up == nil, "Classic: con regiones, sin mejoras ni coalicion")
expect(not c:has_unlock(id, Defs.UNLOCK.railgun) and not c:has_unlock(id, Defs.UNLOCK.mega), "Classic: sin armas extra, aunque el cliente las pida")
local st = GameState.new(map)
st:load_snapshot(c:snapshot())
expect(st.plain == true and st.regions ~= nil, "el telefono del jugador sabe que es Classic")
for _, m in { "competitive", "double", "sink", "crown" } do
	local a, i = nuevo(m)
	expect(a.regions ~= nil and a.up == nil and a.coalition ~= nil and a:has_unlock(i, Defs.UNLOCK.railgun), m .. ": sin selector, con coalicion y armas extra")
end
-- las super: ciudad, puerto y fabrica en nivel 3 (Data/Specials)
local Specials = require("../src/shared/Data/Specials")
expect(c.specials == false and nuevo("competitive").specials == true, "las super: en Competitive si, en Classic no")
expect(Specials.kind(Defs, Defs.S_FACTORY, 0) == "superfactory" and Specials.INFO.superfactory ~= nil, "la fabrica de nivel 3 es Super Factory")
for _, k in Specials.ORDER do
	expect(Specials.INFO[k] ~= nil, k .. " tiene nombre y texto")
end
expect(GameModes.of_lobby("abc", "team") == "classic", "los juegos por equipos publicos son Classic")
expect(#GameModes.MENU == 3 and GameModes.MENU[1].id == "classic" and GameModes.MENU[2].id == "multiplayer"
	and GameModes.MENU[3].id == "competitive", "Solo, Multiplayer y Competitive")
local LobbyRules = require("../src/server/Lobbies/LobbyRules")
for mode, rules in { ffa = "classic", team = "classic", world = "competitive" } do
	local seats = LobbyRules.takes_from(mode)
	expect(#seats == 1 and seats[1] == mode and GameModes.of_lobby("abc", seats[1]) == rules, mode .. " usa " .. rules)
end
expect(GameModes.of_lobby("sin-modo", nil) == "classic", "una sala FFA sin campo mode es Classic")
if fails > 0 then error(fails .. " fallas") end
