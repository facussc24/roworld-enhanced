--!nocheck
-- CAMBIO PROPIO: hacia donde apunta un barco (Map/WakeRoute.heading). El dibujo es horizontal y nunca giraba: el que iba
-- hacia arriba o abajo se veia de costado.
require("./prelude")
local WakeRoute = require("../src/client/Map/WakeRoute")
local fails = 0
local function expect(c, w)
	if c then print("  ok   " .. w) else fails += 1 print("FAIL " .. w) end
end
local W = 2000
local function ruta(n, dx, dy)
	local p, x, y = {}, 500, 500
	for i = 0, n do p[i + 1] = (y + math.floor(i * dy + 0.5)) * W + x + math.floor(i * dx + 0.5) end
	return p
end
expect(WakeRoute.heading(ruta(40, 1, 0), W, 20) == 0, "al este: acostado")
expect(WakeRoute.heading(ruta(40, -1, 0), W, 20) == 0, "al oeste: igual (el dibujo es simetrico)")
expect(WakeRoute.heading(ruta(40, 0, 1), W, 20) == 90, "al sur: parado")
expect(WakeRoute.heading(ruta(40, 0, -1), W, 20) == 90, "al norte: parado")
expect(WakeRoute.heading(ruta(40, 1, 1), W, 20) == 45, "diagonal que baja")
expect(WakeRoute.heading(ruta(40, 1, -1), W, 20) == -45, "diagonal que sube")
-- escalera de a una casilla: no tiene que temblar entre acostado y parado
local esc, x, y = { 500 * W + 500 }, 500, 500
for i = 1, 60 do if i % 2 == 0 then x += 1 else y += 1 end table.insert(esc, y * W + x) end
local vistos = {}
for d = 10, 50 do vistos[WakeRoute.heading(esc, W, d + 0.3)] = true end
local n = 0 for _ in vistos do n += 1 end
expect(n == 1 and vistos[45], "en escalera va en diagonal, sin temblar")
expect(WakeRoute.heading({ 5 }, W, 0) == 0 and WakeRoute.heading({}, W, 0) == 0, "sin camino: acostado")
expect(WakeRoute.heading(ruta(40, 0, 1), W, 0) == 90 and WakeRoute.heading(ruta(40, 0, 1), W, 99) == 90, "en las puntas del viaje tambien")
if fails > 0 then error(fails .. " fallas") end
