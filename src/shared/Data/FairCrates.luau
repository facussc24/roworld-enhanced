--!strict
-- Fair Play Merit Crates (DESIGN_PRINCIPLES.md — League of Legends Hextech-inspired free crates).
--
-- Philosophy: 100% Zero Pay-to-Win.
-- * Gameplay tools are unlocked equally for everyone (Data/Arsenal.FAIR_PLAY).
-- * Free players can earn rare Merit Crates through genuinely strong match performances
--   (wins, high conquests, long competitive runs — never trivial instant-quit farming).
-- * Weekly cap (WEEKLY_CAP = 2) keeps free crates rare and meaningful while allowing dedicated
--   free-to-play commanders to unlock Stars, flags/icons, and cosmetics/FX over time.
local IS_ROBLOX = typeof(game) == "Instance"
local Cosmetics: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Cosmetics)
	else require("./Cosmetics")

local FairCrates = {}

--- Merit points required to earn 1 free Merit Crate (~3 full victories or ~5 strong top runs).
FairCrates.POINTS_PER_CRATE = 100
--- Fair Play cosmetic Star sink: price in Stars to buy & open 1 Cosmetic Crate in the Locker.
FairCrates.STAR_CRATE_PRICE = 15000
--- Maximum free Merit Crates earnable per UTC week (LoL-style scarcity).
FairCrates.WEEKLY_CAP = 2
--- Minimum real play minutes required to earn Merit points (prevents AFK / quick-quit farming).
FairCrates.MIN_PLAY_MIN = 4.0
--- Maximum extra Merit points from Bounty topples / "Rey Intocable" survival per match.
FairCrates.MAX_BOUNTY_MERIT = 30
--- Tighter bounty shard cap in client-reported Solo matches (anti-AFK farming).
FairCrates.MAX_SOLO_BOUNTY_MERIT = 10
--- Maximum total Merit points earnable from a single match (base + bounty).
FairCrates.MAX_MATCH_POINTS = 60
--- Seconds in a UTC week.
FairCrates.WEEK_S = 7 * 86400

--- Published transparent odds for a free Merit Crate.
--- * 30%: Bonus Stars Jackpot (3,500 – 12,000 ★, usable toward 15,000 ★ Cosmetic Crates)
--- * 40%: Unowned Flag / Icon
--- * 30%: Unowned Cosmetic (Skin / Nuke FX / Conquest FX / Emote, weighted by rarity)
FairCrates.ODDS = {
	stars = 0.30,
	flag = 0.40,
	cosmetic = 0.30,
}

FairCrates.STARS_TIERS = {
	{ weight = 0.50, amount = 3500, rarity = "common" },
	{ weight = 0.32, amount = 5000, rarity = "rare" },
	{ weight = 0.14, amount = 7500, rarity = "epic" },
	{ weight = 0.04, amount = 12000, rarity = "legendary" },
}

export type MeritReward = {
	kind: "stars" | "item",
	amount: number?,
	id: string?,
	name: string?,
	rarity: string,
	slot: string?,
}

--- UTC week index for weekly crate cap tracking.
function FairCrates.week_id(unix_s: number?): number
	local t = unix_s or os.time()
	return math.floor(t / FairCrates.WEEK_S)
end

--- Evaluate a completed match result (Data/Stars Tracker result) for Merit points.
--- Returns (points: number, reason: string?).
function FairCrates.evaluate_match(result: any, mode: string?): (number, string?)
	if type(result) ~= "table" then
		return 0, nil
	end
	local minutes = tonumber(result.minutes) or (tonumber(result.ticks) or 0) / 600
	if minutes < FairCrates.MIN_PLAY_MIN then
		return 0, nil
	end
	local won = result.won == true
	local conquests =
		math.max(0, math.floor(tonumber(result.conquests) or tonumber(result.kills) or tonumber(result.eliminations) or 0))
	local shares_frac = if tonumber(result.shares) ~= nil and tonumber(result.field) ~= nil and result.field > 0
		then (tonumber(result.shares) :: number) / (tonumber(result.field) :: number)
		else 0
	local peak = math.clamp(tonumber(result.peak_share) or tonumber(result.peak_land) or shares_frac, 0, 1)
	local pts = 0
	local reason: string? = nil

	if won then
		pts = 35
		reason = "victory"
		if conquests >= 5 then
			pts += 10
		end
	elseif conquests >= 4 or peak >= 0.30 then
		pts = 20
		reason = "dominant"
	elseif conquests >= 2 or peak >= 0.15 then
		pts = 10
		reason = "strong_match"
	elseif minutes >= 8.0 and conquests >= 1 then
		pts = 5
		reason = "hard_fought"
	end

	-- Server-validated bounty topples and "Rey Intocable" survivals (tighter cap in Solo).
	local m = mode or "public"
	local bcap = if m == "public" then FairCrates.MAX_BOUNTY_MERIT else FairCrates.MAX_SOLO_BOUNTY_MERIT
	local bounty_merit = math.clamp(math.floor(tonumber(result.bounty_merit) or 0), 0, bcap)
	if bounty_merit > 0 then
		pts += bounty_merit
		if reason == nil then
			reason = "bounty"
		end
	end

	-- Solo matches earn Merit at half rate (capped tighter than public competitive lobbies).
	if m ~= "public" and pts > 0 then
		pts = math.max(1, math.floor(pts * 0.5))
	end

	return math.clamp(pts, 0, FairCrates.MAX_MATCH_POINTS), reason
end

local function pick_stars(r: number): MeritReward
	local acc = 0.0
	for _, tier in FairCrates.STARS_TIERS do
		acc += tier.weight
		if r <= acc then
			return { kind = "stars", amount = tier.amount, rarity = tier.rarity }
		end
	end
	local last = FairCrates.STARS_TIERS[#FairCrates.STARS_TIERS]
	return { kind = "stars", amount = last.amount, rarity = last.rarity }
end

local function pick_from_pool(pool: { any }, owned: { [string]: boolean }, r_rarity: number, r_item: number): any?
	local by_rarity: { [string]: { any } } = {}
	for _, it in pool do
		if not owned[it.id] then
			local rar = it.rarity or "common"
			local list = by_rarity[rar]
			if list == nil then
				list = {}
				by_rarity[rar] = list
			end
			table.insert(list, it)
		end
	end
	local total_w = 0.0
	local active = {}
	for _, rinfo in Cosmetics.RARITIES do
		local list = by_rarity[rinfo.id]
		if list ~= nil and #list > 0 then
			total_w += rinfo.odds
			table.insert(active, { list = list, w = rinfo.odds })
		end
	end
	if total_w <= 0 then
		return nil
	end
	local target = math.clamp(r_rarity, 0, 0.999999) * total_w
	local acc = 0.0
	local chosen_list = active[#active].list
	for _, entry in active do
		acc += entry.w
		if target <= acc then
			chosen_list = entry.list
			break
		end
	end
	local idx = math.clamp(math.floor(math.clamp(r_item, 0, 0.999999) * #chosen_list) + 1, 1, #chosen_list)
	return chosen_list[idx]
end

--- Roll a free Merit Crate reward given the player's `owned` set and 3 uniform numbers in [0, 1).
--- Never returns a duplicate cosmetic; falls back cleanly to Bonus Stars if a pool is exhausted.
function FairCrates.roll(owned: { [string]: boolean }, r_cat: number, r_rarity: number, r_item: number): MeritReward
	local c = math.clamp(r_cat, 0, 0.999999)
	if c < FairCrates.ODDS.stars then
		return pick_stars(r_rarity)
	end
	local all = Cosmetics.all()
	local flags = {}
	local cosmetics = {}
	for _, it in all do
		if it.kind == "flag" then
			table.insert(flags, it)
		else
			table.insert(cosmetics, it)
		end
	end
	if c < FairCrates.ODDS.stars + FairCrates.ODDS.flag then
		local picked = pick_from_pool(flags, owned, r_rarity, r_item)
		if picked ~= nil then
			return {
				kind = "item",
				id = picked.id,
				name = picked.name,
				rarity = picked.rarity or "common",
				slot = picked.kind,
			}
		end
		return pick_stars(r_rarity)
	end
	local picked = pick_from_pool(cosmetics, owned, r_rarity, r_item)
	if picked ~= nil then
		return {
			kind = "item",
			id = picked.id,
			name = picked.name,
			rarity = picked.rarity or "rare",
			slot = picked.kind,
		}
	end
	return pick_stars(r_rarity)
end

return FairCrates
