--!nocheck
-- Live configuration with fake storage. Never calls MarketplaceService or a Roblox data store.
require("./prelude")
local Config = require("../src/shared/Data/GameConfig")
local Cosmetics = require("../src/shared/Data/Cosmetics")
local Products = require("../src/shared/Data/Products")
local Arsenal = require("../src/shared/Data/Arsenal")
local Subscription = require("../src/shared/Data/Subscription")
local Ranks = require("../src/shared/Data/Ranks")
local Purchases = require("../src/server/Purchases")
local Defs = require("../src/shared/Core/Defs")
local Hit = require("../src/client/Map/StructureHit")
local UIRules = require("../src/client/UI/UIRules")

assert(Config.FAIR_PLAY and not Config.USE_UPSTREAM_IDS and Subscription.id() == "")
assert(Arsenal.mask(nil) == Defs.UNLOCK_FAIR_ALL and not Arsenal.next_goal({}))
local offer = UIRules.result_offers({ total = 900 }, { loaded = true }, Arsenal)
assert(not offer.goal and not offer.x2)
for key, p in Products do
	assert(key == "skin_rainbow" or p.id == 0, "unexpected live product: " .. key)
end
assert(Products.skin_rainbow.id == 3755728327 and Products.skin_rainbow.robux == 199)
assert(Purchases.kind_of(Products.skin_rainbow.id) == "skin:rainbow")
assert(Cosmetics.star_price(Cosmetics.item("rainbow")) == nil)
local p = { UserId = 91, Name = "Test" }
local rows = { u91 = { stars = 50000, stars_earned = 50000 } }
local down = false
local store = {}
function store:GetAsync(k) return rows[k] end
function store:UpdateAsync(k, fn)
	if down then error("offline") end
	local v = fn(rows[k])
	if v then rows[k] = v end
	return v
end
Purchases.configure({
	datastore = store,
	players = { GetPlayerByUserId = function(_, id) return if id == p.UserId then p else nil end },
})
Purchases.load(p)
assert(not Purchases.use(p, "takeover"))
assert(not Purchases.buy_skin(p, "rainbow"))
assert(not Purchases.equip(p, "skin", "rainbow"))
local receipt = { PlayerId = p.UserId, ProductId = Products.skin_rainbow.id, PurchaseId = "rain-1" }
down = true
assert(Purchases.process_receipt(receipt) == "not_processed" and not Purchases.owns(p, "rainbow"))
down = false
assert(Purchases.process_receipt(receipt) == "granted" and Purchases.equipped(p).skin == "rainbow")
assert(Purchases.process_receipt(receipt) == "granted" and Purchases.stars(p) == 50000)
assert(#rows.u91.receipts == 1 and rows.u91.owned.rainbow)
Purchases.release(p)
p = { UserId = 91, Name = "Test" }
Purchases.load(p)
assert(Purchases.owns(p, "rainbow") and Purchases.equipped(p).skin == "rainbow")
local price = Cosmetics.star_price(Cosmetics.item("stripes"))
assert(price and Purchases.buy_skin(p, "stripes") and Purchases.stars(p) == 50000 - price)
assert(not Purchases.buy_skin(p, "stripes") and Purchases.stars(p) == 50000 - price)
assert(Purchases.inventory(p).stars_earned == 50000)
for i, row in Ranks.LIST do
	local rank, name, progress, left, following = Ranks.of(row[2])
	assert(rank == i and name == row[1])
	if i == #Ranks.LIST then
		assert(following == nil and left == 0 and progress == 1)
	else
		assert(left == Ranks.LIST[i+1][2] - row[2] and progress == 0 and following == Ranks.LIST[i+1][1])
	end
end
local plates = { [2] = { x = 10, y = 10, size = 20 }, [3] = { x = 28, y = 10, size = 20 } }
assert(Hit.nearest(plates, {}, Vector2.new(-4, 10)) == nil)
assert(Hit.nearest(plates, { [2] = true }, Vector2.new(-4, 10)) == 2)
assert(Hit.nearest(plates, {}, Vector2.new(19, 10)) == 2)
assert(Hit.nearest(plates, {}, Vector2.new(20, 10)) == 3)
assert(Hit.nearest({}, {}, Vector2.new(10, 10)) == nil)
print("Conquistia: Fair Play, receipts, rejoin, ranks and map icons passed")

-- Two competing super factories, one capture and then loss of the active one.
local F = require("./simsys_fixture")
local sim = F.new_sim(22)
sim.specials = true
local a = F.owner(sim, "A", Defs.KIND_HUMAN)
local b = F.owner(sim, "B", Defs.KIND_HUMAN)
local function factory(id, x)
	local t = F.claim(sim, id, x, 120, 4)
	assert(buffer.readi32(sim.owner, t*4) == id)
	local s = sim:add_struct(Defs.S_FACTORY, id, t)
	sim:upgrade_struct(s)
	sim:upgrade_struct(s)
	return s
end
local home, other = factory(a, 700), factory(b, 712)
F.advance(sim, 500)
sim:construction_tick()
assert(sim:special(home) == "superfactory" and sim:special(other) == "superfactory")
sim:set_owner(other.tile, a)
assert(other.owner == a and other.level == 3 and sim:special(other) == nil)
assert(sim:special(home) == "superfactory" and #sim:special_rows() == 1)
sim:destroy_struct(home)
assert(sim:special(other) == "superfactory" and #sim:special_rows() == 1)
sim:set_owner(other.tile, b)
assert(sim:special(other) == "superfactory" and sim:special_rows()[1][1] == b)
print("Conquistia: special building capture, fallback and recapture passed")
