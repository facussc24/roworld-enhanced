--!strict
-- CAMBIO PROPIO (2026-12-29): las mejoras de la partida (Core/SimUpgrades). En cuatro momentos cada nacion
-- elige una de tres; duran esa partida, son iguales para todos y no se venden.
-- El primer momento cae a proposito antes del minuto 1: la mitad de los nuevos se iba entre su primer
-- ataque y el minuto 3 sin nada nuevo para decidir (Data/Tutorial).
local Upgrades = {}

--- Pasos (10 por segundo) desde que empieza el juego.
Upgrades.AT = { 450, 1800, 3900, 6600 }
Upgrades.LIST = {
	{ key = "growth", name = "Fast Recruits", text = "Troops grow 10% faster", icon = "troops", growth = 1.1 },
	{ key = "cap", name = "Big Barracks", text = "Hold 6% more troops", icon = "city", cap = 1.06 },
	{ key = "speed", name = "Blitz", text = "Attacks move 12% faster", icon = "attack", speed = 1.12 },
	{ key = "loss", name = "Strong Armor", text = "Lose 6% fewer troops when you attack", icon = "skull", loss = 0.94 },
	{ key = "guard", name = "Iron Border", text = "Enemies lose 12% more attacking you", icon = "defense", guard = 1.12 },
	{ key = "gold", name = "Tax Office", text = "+500 gold every second", icon = "gold", gold = 500 },
	{ key = "trade", name = "Merchants", text = "Ships and trains pay you 10% more", icon = "port", trade = 1.1 },
	{ key = "cost", name = "Engineers", text = "Buildings cost you 8% less", icon = "factory", cost = 0.92 },
	--- (solo en la primera ronda: despues casi no queda tierra vacia)
	{ key = "explore", name = "Explorers", text = "Take empty land 30% faster", icon = "globe", explore = 1.3, first = true },
}
local by: { [string]: number } = {}
for i, u in Upgrades.LIST do
	by[u.key] = i
end
Upgrades.INDEX = by
return Upgrades
