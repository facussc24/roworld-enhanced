--!nocheck
-- CAMBIO PROPIO: el tope por dia de las estrellas en solitario (Purchases.SOLO_DAY_CAP), los efectos con estrellas
-- y el arcoiris, que es solo de Robux.
require("./prelude")
local Purchases = require("../src/server/Purchases")
local Rewards = require("../src/server/Rewards")
local Products = require("../src/shared/Data/Products")
local fails = 0
local function expect(c, w)
	if c then print("  ok   " .. w) else fails += 1 print("FAIL " .. w) end
end
local data, roto = {}, false
local store = {
	GetAsync = function(_, k) return data[k] end,
	UpdateAsync = function(_, k, f)
		if roto then error("caido") end
		local v = f(data[k])
		if v ~= nil then data[k] = v end
		return data[k]
	end,
}
local reloj = 86400 * 20000
Purchases.reset()
local adentro -- (el jugador conectado)
Purchases.configure({ datastore = store, now = function() return reloj end, players = { GetPlayerByUserId = function(_, id) return if id == 77 then adentro else nil end } })
local p = { UserId = 77 }
adentro = p
Purchases.load(p)
local CAP = Purchases.SOLO_DAY_CAP
Purchases.add_stars(p, CAP - 500, true)
expect(Purchases.solo_left(p) == 500, "quedan 500 hoy: " .. Purchases.solo_left(p))
Purchases.add_stars(p, 4000, true)
expect(Purchases.stars(p) == CAP, "no pasa del tope aunque se pida mas: " .. Purchases.stars(p))
Purchases.add_stars(p, 1000)
expect(Purchases.stars(p) == CAP + 1000, "una partida publica paga igual con el tope lleno")
Purchases.release(p)
local q = { UserId = 77 }
adentro = q
Purchases.load(q)
expect(Purchases.solo_left(q) == 0, "salir y volver a entrar no lo reinicia")
-- el camino entero: resultado en solitario del telefono
local t = 1000
Rewards.reset()
Rewards.configure({ add_stars = Purchases.add_stars, solo_left = Purchases.solo_left, now = function() return t end })
local mentira = { spawned = true, won = true, minutes = 200, shares = 1000, kills = 200, place = 1, field = 50, left = true }
Rewards.solo_started(q, "solo2")
t += 3600
expect(Rewards.solo_result(q, mentira) == 0, "con el tope lleno un informe inventado no paga")
reloj += 86400
Rewards.solo_started(q, "solo2")
t += 3600
local pago = Rewards.solo_result(q, mentira)
expect(pago > 0 and pago <= CAP, "al otro dia vuelve a pagar, dentro del tope: " .. pago)
-- compras
expect(not Purchases.buy_unlock(q, "skin:rainbow"), "el arcoiris no se compra con estrellas")
expect(Purchases.buy_unlock(q, "skin:nuke_frost"), "un efecto se compra con estrellas")
expect(not Purchases.buy_unlock(q, "skin:nuke_frost"), "y no se cobra dos veces")
expect(Purchases.equipped(q).nuke_fx == "nuke_frost", "queda puesto")
Products.skin_rainbow.id = 999
local function recibo(id) return Purchases.process_receipt({ PlayerId = 77, ProductId = 999, PurchaseId = id, CurrencySpent = 199 }) end
roto = true
expect(recibo("r1") ~= "granted", "si el guardado esta caido no se da por cobrado")
roto = false
expect(recibo("r1") == "granted" and Purchases.owns(q, "rainbow"), "el recibo entrega el arcoiris")
local antes = Purchases.stars(q)
expect(recibo("r1") == "granted" and Purchases.stars(q) == antes, "el mismo recibo repetido no entrega dos veces")
Purchases.release(q)
local r = { UserId = 77 }
Purchases.load(r)
expect(Purchases.owns(r, "rainbow") and Purchases.equipped(r).skin == "rainbow", "sigue puesto al volver a entrar")
if fails > 0 then error(fails .. " fallas") end
