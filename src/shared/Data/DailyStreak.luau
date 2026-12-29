--!strict
-- 7-Day Daily Login Streak (ROADMAP.md — D1/D7 Retention, 100% Fair Play).
--
-- Pure deterministic UTC calendar day progression persisted inside server/Purchases' existing
-- player Record (zero extra DataStore calls). Rewards scaling Stars on Days 1-6 and Stars +
-- 50 Crate Shards (half a Free Crate, or a full crate if the player already holds >= 50 shards)
-- on Day 7. Zero Pay-to-Win.
local DailyStreak = {}

export type StreakReward = {
	day: number,
	stars: number,
	merit: number,
	short: string,
}

export type StreakStatus = {
	today: number,
	streak_day: number,
	last_claim_day: number,
	next_day: number,
	can_claim: boolean,
	claimed_today: boolean,
	streak_broken: boolean,
	reward: StreakReward,
}

DailyStreak.DAYS = 7

DailyStreak.REWARDS = {
	{ day = 1, stars = 500, merit = 0, short = "500★" },
	{ day = 2, stars = 750, merit = 0, short = "750★" },
	{ day = 3, stars = 1000, merit = 0, short = "1K★" },
	{ day = 4, stars = 1250, merit = 0, short = "1.2K★" },
	{ day = 5, stars = 1500, merit = 0, short = "1.5K★" },
	{ day = 6, stars = 2000, merit = 0, short = "2K★" },
	{ day = 7, stars = 2500, merit = 50, short = "+50◆" },
} :: { StreakReward }

--- UTC day number (matches Data/DailyQuests.day_id and Data/Subscription.day).
function DailyStreak.day_id(unix_s: number?): number
	return math.floor((unix_s or os.time()) / 86400)
end

function DailyStreak.reward_for(day_index: number): StreakReward
	local idx = math.clamp(math.floor(tonumber(day_index) or 1), 1, DailyStreak.DAYS)
	return DailyStreak.REWARDS[idx]
end

--- Compute the player's current 7-day streak status for UTC day `today`.
--- `streak_day` is the last claimed day in the cycle (0..7); `last_claim_day` is the UTC day id
--- when that claim occurred (0 = never).
function DailyStreak.status(streak_day: number?, last_claim_day: number?, today: number?): StreakStatus
	local tday = math.max(0, math.floor(tonumber(today) or DailyStreak.day_id()))
	local sday = math.clamp(math.floor(tonumber(streak_day) or 0), 0, DailyStreak.DAYS)
	local last = math.max(0, math.floor(tonumber(last_claim_day) or 0))

	-- Same day OR cross-server UTC midnight clock skew (last > tday): never allow double-claim or wipe streak!
	if last >= tday and last > 0 then
		local cur = math.clamp(if sday > 0 then sday else 1, 1, DailyStreak.DAYS)
		local nxt = if cur >= DailyStreak.DAYS then 1 else (cur + 1)
		return {
			today = tday,
			streak_day = cur,
			last_claim_day = last,
			next_day = nxt,
			can_claim = false,
			claimed_today = true,
			streak_broken = false,
			reward = DailyStreak.reward_for(cur),
		}
	end

	if last > 0 and last == tday - 1 then
		local nxt = if sday >= DailyStreak.DAYS or sday <= 0 then 1 else (sday + 1)
		return {
			today = tday,
			streak_day = if nxt == 1 then 0 else sday,
			last_claim_day = last,
			next_day = nxt,
			can_claim = true,
			claimed_today = false,
			streak_broken = false,
			reward = DailyStreak.reward_for(nxt),
		}
	end

	-- First login, missed >= 1 UTC day, or invalid future timestamp: start fresh at Day 1.
	local broken = last > 0 and last < tday - 1
	return {
		today = tday,
		streak_day = 0,
		last_claim_day = last,
		next_day = 1,
		can_claim = true,
		claimed_today = false,
		streak_broken = broken,
		reward = DailyStreak.reward_for(1),
	}
end

return DailyStreak
