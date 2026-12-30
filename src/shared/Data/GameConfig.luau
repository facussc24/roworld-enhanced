--!strict
-- Centralized Experience Configuration (PUBLISH_CHECKLIST.md).
--
-- Edit THIS single file before publishing to Roblox Production so you never have to hunt for
-- hardcoded upstream Universe IDs, Developer Product IDs, Subscription IDs, Admin UserIds, or
-- GNU AGPL v3.0 source links across the codebase.
local GameConfig = {}

--- Display name of your Roblox experience.
GameConfig.GAME_NAME = "Conquistia"

--- Big title screen wordmark (keep short <= 10 chars so it stays clear of top-right buttons).
GameConfig.TITLE_WORDMARK = "CONQUISTIA"

--- Public GitHub repository for GNU AGPL v3.0 source availability notice (Help & Credits).
GameConfig.SOURCE_REPO = "facussc24/roworld-enhanced"

--- Replace with YOUR OWN Roblox UniverseId once published (0 = disable upstream prod coupling).
GameConfig.UNIVERSE_ID = 10797157970

--- Keep false to run 100% on Roblox's built-in free MemoryStoreService (no external server needed).
GameConfig.USE_EXTERNAL_LOBBY_SERVICE = false

--- Safety guard: keep false on your own Roblox experience so upstream Snick Developer Product IDs
--- and Subscription IDs are neutralized to 0 / "" (hidden cleanly with zero broken prompts) until
--- you paste YOUR OWN Creator Dashboard IDs in PRODUCT_IDS / SUBSCRIPTION_ID below.
GameConfig.USE_UPSTREAM_IDS = false

--- Roblox UserIds granted instant in-game admin tools on live servers (e.g. `{ 123456789 }`).
--- The experience owner and Studio playtesters are always admins automatically.
GameConfig.ADMIN_USER_IDS = {} :: { number }

--- Required GNU AGPL v3.0 attribution line (keep visible in Title Screen & Help/Credits).
GameConfig.CREDITS_LINE = "© OpenFront and Contributors  ·  Music: APM Music  ·  GNU AGPL v3"

--- Fair Play enforcement (DESIGN_PRINCIPLES.md): 100% Zero Pay-to-Win.
--- All combat tools (Mega Nuke, Scattershot, Reinforcements, Artillery, Airfield, Railgun) are
--- free for everyone; P2W products (Starter Pack, Takeover, Rapid Reload, combat unlocks) stay
--- disabled even if an ID is present. Monetization is strictly cosmetic.
GameConfig.FAIR_PLAY = true

--- Products blocked whenever GameConfig.FAIR_PLAY is true (combat / P2W advantages).
GameConfig.FAIR_BLOCKED_PRODUCTS = {
	starter_pack = true,
	takeover = true,
	unlock_reload2x = true,
	unlock_mega = true,
	unlock_scatter = true,
	unlock_reinforce = true,
	unlock_artillery = true,
	unlock_airfield = true,
	unlock_railgun = true,
	-- CAMBIO PROPIO: tampoco cajas al azar, aunque alguien cargue su numero
	crate = true,
	crate_first = true,
	crate3 = true,
	crate10 = true,
} :: { [string]: boolean }

--- Los productos de Robux (Creator Dashboard -> Monetization -> Developer Products). ESTE es el unico
--- lugar donde van los numeros: Data/Products deja en 0 (oculto) todo lo que no este aca.
--- No hay cajas al azar a proposito (docs: "sin cajas sorpresa, sin azar, sin poder por Robux").
GameConfig.PRODUCT_IDS = {
	skin_rainbow = 3755728327, -- el territorio arcoiris: 199 Robux (creado el 29/12/2026)
} :: { [string]: number }

--- Optional Roblox Monthly Subscription ID ("EXP-..." from Creator Dashboard -> Subscriptions).
--- Leave "" to keep the General subscription offer cleanly hidden with zero API calls.
--- (Con FAIR_PLAY no se usa: da una caja o estrellas por entrar cada dia. Data/Subscription)
GameConfig.SUBSCRIPTION_ID = ""

--- True when product `key` is forbidden by Fair Play Zero-P2W policy.
function GameConfig.is_fair_blocked_product(key: string): boolean
	return GameConfig.FAIR_PLAY and GameConfig.FAIR_BLOCKED_PRODUCTS[key] == true
end

--- Returns the configured Developer Product ID for `key`, or nil when not configured / blocked.
function GameConfig.product_id(key: string): number?
	if GameConfig.is_fair_blocked_product(key) then
		return nil
	end
	local id = GameConfig.PRODUCT_IDS[key]
	if type(id) == "number" and id > 0 then
		return math.floor(id)
	end
	return nil
end

function GameConfig.is_admin(user_id: number): boolean
	return table.find(GameConfig.ADMIN_USER_IDS, user_id) ~= nil
end

return GameConfig
