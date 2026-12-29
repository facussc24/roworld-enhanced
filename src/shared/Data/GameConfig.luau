--!strict
-- Centralized Experience Configuration (PUBLISH_CHECKLIST.md).
--
-- Edit THIS single file when configuring your own Roblox experience before publishing so you do not
-- have to hunt for hardcoded upstream Universe IDs, Product IDs, or credits across the codebase.
local GameConfig = {}

--- Display name of your Roblox experience.
GameConfig.GAME_NAME = "RoWorld Enhanced"

--- Replace with your own Roblox UniverseId (0 = disable upstream external lobby/staging coupling).
GameConfig.UNIVERSE_ID = 0

--- Keep false to run 100% on Roblox's built-in free MemoryStoreService (no external server needed).
GameConfig.USE_EXTERNAL_LOBBY_SERVICE = false

--- Roblox UserIds granted in-game admin tools (e.g. `{ 123456789 }`).
GameConfig.ADMIN_USER_IDS = {} :: { number }

--- Required GNU AGPL v3.0 attribution line (keep visible in Credits / Help).
GameConfig.CREDITS_LINE = "© OpenFront and Contributors · RoWorld · GNU AGPL v3"

--- Fair Play enforcement (DESIGN_PRINCIPLES.md): 100% Zero Pay-to-Win.
--- All combat tools are free for everyone; paid items are strictly cosmetic.
GameConfig.FAIR_PLAY = true

--- Replace values with YOUR OWN Creator Dashboard Developer Product IDs (0 = keep default / hidden).
--- Only cosmetic items are listed here (zero Pay-to-Win products).
GameConfig.PRODUCT_IDS = {
	crate = 0, -- Standard cosmetic crate (e.g. 49 Robux)
	crate_first = 0, -- Discounted first cosmetic crate (e.g. 15 Robux)
	crate3 = 0, -- 3x cosmetic crate bundle (e.g. 100 Robux)
	crate10 = 0, -- 10x cosmetic crate bundle (e.g. 299 Robux)
} :: { [string]: number }

--- Returns the overridden Developer Product ID for `key`, or nil when not configured here.
function GameConfig.product_id(key: string): number?
	local id = GameConfig.PRODUCT_IDS[key]
	if type(id) == "number" and id > 0 then
		return id
	end
	return nil
end

function GameConfig.is_admin(user_id: number): boolean
	return table.find(GameConfig.ADMIN_USER_IDS, user_id) ~= nil
end

return GameConfig
