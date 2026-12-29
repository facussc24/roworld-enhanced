--!nocheck
-- 7-Day Daily Login Streak (Data/DailyStreak + server/Purchases.claim_streak + Fair Play crate rollover).
-- Run: .bin/lune run tests/daily_streak.luau
require("./prelude")

local DailyStreak = require("../src/shared/Data/DailyStreak")
local FairCrates = require("../src/shared/Data/FairCrates")
local Purchases = require("../src/server/Purchases")
local Locale = require("../src/shared/Data/Locale")

local fails = 0
local total = 0
local function expect(cond: any, what: string)
	total += 1
	if cond then
		print("  ok   " .. what)
	else
		fails += 1
		print("FAIL " .. what)
	end
end

-- =============================================================================================
print("1. DailyStreak.status progression (Days 1..7, wraparound, missed day, same-day idempotency)")
do
	local D0 = 20800
	-- First time ever -> Day 1 claimable
	local s1 = DailyStreak.status(0, 0, D0)
	expect(s1.can_claim and not s1.claimed_today and s1.next_day == 1 and s1.reward.stars == 500, "fresh player starts at Day 1 (500 Stars)")

	-- Same day after claiming Day 1 -> cannot claim again
	local s1_done = DailyStreak.status(1, D0, D0)
	expect(not s1_done.can_claim and s1_done.claimed_today and s1_done.streak_day == 1 and s1_done.next_day == 2, "same day stays claimed")

	-- Consecutive Day 2..7
	for d = 2, 7 do
		local st = DailyStreak.status(d - 1, D0 + d - 2, D0 + d - 1)
		expect(st.can_claim and st.next_day == d and not st.streak_broken, "consecutive Day " .. tostring(d) .. " advances cleanly")
	end

	-- Day 7 reward has +50 Crate Shards (merit)
	local r7 = DailyStreak.reward_for(7)
	expect(r7.stars == 2500 and r7.merit == 50, "Day 7 awards 2500 Stars + 50 Crate Shards")

	-- Day 8 (day after Day 7) wraps cleanly back to Day 1 without marking broken
	local s_wrap = DailyStreak.status(7, D0 + 6, D0 + 7)
	expect(s_wrap.can_claim and s_wrap.next_day == 1 and not s_wrap.streak_broken and s_wrap.streak_day == 0, "Day 8 wraps to Day 1 cleanly")

	-- Missed a day (last = D0 + 3, today = D0 + 5) -> resets to Day 1 with streak_broken = true
	local s_miss = DailyStreak.status(4, D0 + 3, D0 + 5)
	expect(s_miss.can_claim and s_miss.next_day == 1 and s_miss.streak_broken, "missing >= 1 UTC day resets to Day 1")

	-- Clock skew (future last_claim_day across servers at UTC midnight) -> preserves streak & blocks double-claim!
	local s_skew = DailyStreak.status(3, D0 + 99, D0)
	expect(not s_skew.can_claim and s_skew.claimed_today and s_skew.streak_day == 3, "future clock skew preserves streak without double-claim")
end

-- =============================================================================================
print("2. Purchases.claim_streak end-to-end (double-claim guard + Day 7 Free Crate rollover)")
do
	local store_rows: { [string]: any } = {}
	local cur_time = 20800 * 86400 + 3600
	local last_streak_push: any = nil

	Purchases.reset()
	Purchases.configure({
		datastore = {
			GetAsync = function(_self, k)
				return store_rows[k]
			end,
			UpdateAsync = function(_self, k, fn)
				local v = fn(store_rows[k])
				if v ~= nil then
					store_rows[k] = v
				end
				return v
			end,
		},
		now = function()
			return cur_time
		end,
		streak = function(_p, view)
			last_streak_push = view
		end,
	})

	local player = { UserId = 9001, Name = "Tester" }
	Purchases.load(player)

	-- Claim Day 1
	local ok1, rew1 = Purchases.claim_streak(player)
	expect(ok1 and type(rew1) == "table" and rew1.day == 1 and rew1.stars == 500 and rew1.merit == 0, "claim Day 1 succeeds")
	expect(last_streak_push ~= nil and last_streak_push.claimed_today and last_streak_push.streak_day == 1, "streak push updated")

	-- Immediate double-claim MUST fail
	local ok_dup, err_dup = Purchases.claim_streak(player)
	expect(not ok_dup and err_dup == "already claimed", "same-day double-claim blocked")

	-- Pre-seed 60 Crate Shards, then advance Days 2..7 so Day 7's +50 Shards crosses 100 -> grants 1 Free Crate!
	Purchases.add_merit(player, 60)
	for d = 2, 7 do
		cur_time += 86400
		local okd, rewd = Purchases.claim_streak(player)
		expect(okd and type(rewd) == "table" and rewd.day == d, "claim Day " .. tostring(d) .. " succeeds")
		if d == 7 then
			expect(rewd.stars == 2500 and rewd.merit == 50 and rewd.earned_crate == true, "Day 7 +50 Shards rolls 60->110 and unlocks 1 Free Crate")
		end
	end

	local inv = Purchases.inventory(player)
	expect(inv.merit.pts == 10 and inv.merit.crates == 1, "post-Day-7 inventory holds 10 leftover shards and 1 free crate")
	expect(inv.starter == false, "Fair Play disables legacy P2W Starter Pack")

	-- Locale ES / EN checks
	Locale.set_lang("es")
	expect(string.find(Locale.t("streak_claimed_full", 7, 2500, 50), "Fragmentos") ~= nil, "Spanish streak toast uses Fragmentos")
	Locale.set_lang("en")
	expect(string.find(Locale.t("streak_claimed_full", 7, 2500, 50), "Crate Shards") ~= nil, "English streak toast uses Crate Shards")
	Locale.set_lang(nil)
end

print(string.format("daily_streak: %d/%d passed", total - fails, total))
if fails > 0 then
	error(string.format("daily_streak: %d failures", fails))
end
