--!nocheck
-- Bounty System & Anti-Snowball (Core/SimBounty, Ev.BOUNTY, Core/GameState, Net/Protocol,
-- Data/Stars, Data/FairCrates, Data/DailyQuests, Data/Locale).
-- Run: .bin/lune run tests/sim_bounty.luau
require("./prelude")

local Defs = require("../src/shared/Core/Defs")
local Ev = require("../src/shared/Core/Ev")
local WorldMap = require("../src/shared/Core/WorldMap")
local Sim = require("../src/shared/Core/Sim")
local SimBounty = require("../src/shared/Core/SimBounty")
local GameState = require("../src/shared/Core/GameState")
local Protocol = require("../src/shared/Net/Protocol")
local Stars = require("../src/shared/Data/Stars")
local FairCrates = require("../src/shared/Data/FairCrates")
local DailyQuests = require("../src/shared/Data/DailyQuests")
local Locale = require("../src/shared/Data/Locale")

local map = WorldMap.get("onion")
local LAND = map.land_count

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

--- Build a clean PLAYING Sim with no nations / tribes so exact land shares are deterministic.
local function make_sim(teams: any?): any
	local sim = Sim.new(map, {
		seed = 7,
		difficulty = 1,
		tribes = 0,
		nations = false,
		max_humans = 0,
		time_limit_s = 0,
		teams = teams,
	})
	sim.phase = Defs.PHASE_PLAYING
	sim.playing_since = 0
	sim.tick = 0
	sim.d_ev = {}
	sim.d_tiles = {}
	sim.d_flags = {}
	return sim
end

local function make_owner(sim: any, name: string, kind: number?): number
	local id = sim:add_owner(name, 0xFFD23FFF, kind or Defs.KIND_HUMAN)
	sim.o_spawned[id] = 1
	sim.o_gold[id] = 0
	sim.o_troops[id] = 50000
	if (kind or Defs.KIND_HUMAN) == Defs.KIND_HUMAN then
		table.insert(sim.humans, id)
	end
	return id
end

--- Assign contiguous land slice [start_idx .. start_idx + count - 1] (0-based into land_list) to `owner_id`.
local function grant_slice(sim: any, owner_id: number, start_idx: number, count: number)
	for k = start_idx, math.min(start_idx + count - 1, LAND - 1) do
		sim:set_owner(map:land_tile(k), owner_id)
	end
end

local function bounty_events(sim: any): { { any } }
	local out = {}
	for _, e in sim.d_ev do
		if e[1] == Ev.BOUNTY then
			table.insert(out, e)
		end
	end
	return out
end

local function clear_deltas(sim: any)
	sim.d_ev = {}
	sim.d_tiles = {}
	sim.d_flags = {}
end

-- =============================================================================================
print("1. Hegemony thresholds (25% / 38% / 50%), 180s play gate, and -3% hysteresis")
do
	local sim = make_sim()
	local A = make_owner(sim, "Leader")
	local B = make_owner(sim, "Rival")
	local t26 = math.ceil(LAND * 0.26)
	local t39 = math.ceil(LAND * 0.39)
	local t51 = math.ceil(LAND * 0.51)

	grant_slice(sim, A, 0, t26)
	grant_slice(sim, B, math.floor(LAND * 0.60), math.floor(LAND * 0.10))
	clear_deltas(sim)

	-- Before 180 s (1800 ticks): no Hegemony bounty yet.
	sim.tick = 1790
	sim:_bounty_tick()
	expect(sim:get_bounty(A) == nil, "no Hegemony bounty before 180 s of play")

	-- At 180 s (1800 ticks) with 26% land: Level 1 (Amenaza / Threat).
	sim.tick = 1800
	sim:_bounty_tick()
	local b1 = sim:get_bounty(A)
	expect(b1 ~= nil and b1.kind == Ev.BOUNTY_LEADER and b1.level == 1, "Level 1 activates at >= 25% after 180 s")
	expect(b1 ~= nil and b1.pool_gold == 250000, "Level 1 pool is 250K gold")
	local evs1 = bounty_events(sim)
	expect(#evs1 == 1 and evs1[1][2] == Ev.BOUNTY_SET and evs1[1][3] == A and evs1[1][5] == 1, "Ev.BOUNTY SET L1 emitted")

	-- Grow to 39% -> Level 2 (Tirano / Tyrant).
	clear_deltas(sim)
	grant_slice(sim, A, t26, t39 - t26)
	sim.tick = 1810
	sim:_bounty_tick()
	local b2 = sim:get_bounty(A)
	expect(b2 ~= nil and b2.level == 2 and b2.pool_gold == 600000, "Level 2 activates at >= 38% (600K pool)")

	-- Grow to 51% -> Level 3 (Emperador Objetivo / Target Emperor).
	clear_deltas(sim)
	grant_slice(sim, A, t39, t51 - t39)
	sim.tick = 1820
	sim:_bounty_tick()
	local b3 = sim:get_bounty(A)
	expect(b3 ~= nil and b3.level == 3 and b3.pool_gold == 1200000, "Level 3 activates at >= 50% (1.2M pool)")

	-- Hysteresis (-3%): dropping to 48% (within 50% - 3% = 47%) stays Level 3.
	clear_deltas(sim)
	local t48 = math.floor(LAND * 0.48)
	grant_slice(sim, 0, t48, t51 - t48)
	sim.tick = 1830
	sim:_bounty_tick()
	expect(sim:get_bounty(A) ~= nil and sim:get_bounty(A).level == 3, "hysteresis keeps L3 at 48% (>= 47%)")

	-- Calm shrinkage below 47% (no enemy siege) -> downgrades to L2 (45%).
	local t45 = math.floor(LAND * 0.45)
	grant_slice(sim, 0, t45, t48 - t45)
	sim.tick = 1840
	sim:_bounty_tick()
	expect(sim:get_bounty(A) ~= nil and sim:get_bounty(A).level == 2, "calm drop below 47% downgrades L3 -> L2")

	-- Hysteresis at L1: drop to 23% (within 25% - 3% = 22%) -> stays L1.
	local t23 = math.floor(LAND * 0.23)
	grant_slice(sim, 0, t23, t45 - t23)
	sim.tick = 1850
	sim:_bounty_tick()
	expect(sim:get_bounty(A) ~= nil and sim:get_bounty(A).level == 1, "hysteresis keeps L1 at 23% (>= 22%)")

	-- Drop to 21% (< 22%) while still #1 -> clears cleanly via ACTION_CLEAR.
	clear_deltas(sim)
	local t21 = math.floor(LAND * 0.21)
	grant_slice(sim, 0, t21, t23 - t21)
	sim.tick = 1860
	sim:_bounty_tick()
	local evs_clr = bounty_events(sim)
	expect(sim:get_bounty(A) == nil, "below 22% while still #1 clears L1 bounty")
	expect(#evs_clr == 1 and evs_clr[1][2] == Ev.BOUNTY_CLEAR, "Ev.BOUNTY CLEAR emitted")
end

-- =============================================================================================
print("2. Traitor mini-bounty (90s) and Hegemony overlap protection")
do
	local sim = make_sim()
	local A = make_owner(sim, "Betrayer")
	local B = make_owner(sim, "Victim")
	grant_slice(sim, A, 0, math.floor(LAND * 0.08))
	grant_slice(sim, B, math.floor(LAND * 0.70), math.floor(LAND * 0.08))
	sim.tick = 100
	sim:form_alliance(A, B)
	clear_deltas(sim)

	sim.tick = 200
	sim:ally_break(A, B)
	local bt = sim:get_bounty(A)
	expect(
		bt ~= nil and bt.kind == Ev.BOUNTY_TRAITOR and bt.level == 1 and bt.pool_gold == 150000,
		"alliance betrayal activates 150K Traitor Mini-Bounty"
	)
	expect(bt ~= nil and bt.expires_tick == 200 + SimBounty.TRAITOR_DURATION_TICKS, "expires in exactly 90 s (900 ticks)")

	-- Still active at 89 s (tick 1090).
	sim.tick = 1090
	sim:_bounty_tick()
	expect(sim:get_bounty(A) ~= nil, "Traitor Mini-Bounty stays active before 90 s")

	-- Expires cleanly at 90 s (tick 1100).
	clear_deltas(sim)
	sim.tick = 1100
	sim:_bounty_tick()
	expect(sim:get_bounty(A) == nil, "Traitor Mini-Bounty expires at 90 s")
	expect(#bounty_events(sim) == 1 and bounty_events(sim)[1][2] == Ev.BOUNTY_CLEAR, "expiry emits BOUNTY_CLEAR")

	-- Hegemony leader betraying an ally MUST keep Hegemony bounty (never downgrade to Traitor!).
	local t39 = math.ceil(LAND * 0.39)
	grant_slice(sim, A, 0, t39)
	sim.tick = 1800
	sim:_bounty_tick()
	expect(sim:get_bounty(A) ~= nil and sim:get_bounty(A).kind == Ev.BOUNTY_LEADER and sim:get_bounty(A).level == 2, "A has L2 Hegemony")
	sim:form_alliance(A, B)
	sim.tick = 1850
	sim:ally_break(A, B)
	local still = sim:get_bounty(A)
	expect(
		still ~= nil and still.kind == Ev.BOUNTY_LEADER and still.level == 2 and still.expires_tick == 0,
		"Hegemony leader betraying ally keeps L2 Hegemony (not downgraded to 90 s traitor)"
	)

	-- Traitor who grows to >= 25% #1 after 180 s promotes from Traitor -> Hegemony.
	local C = make_owner(sim, "Climber")
	grant_slice(sim, C, math.floor(LAND * 0.50), math.floor(LAND * 0.05))
	sim:form_alliance(C, B)
	sim.tick = 1900
	sim:ally_break(C, B)
	expect(sim:get_bounty(C) ~= nil and sim:get_bounty(C).kind == Ev.BOUNTY_TRAITOR, "C starts as Traitor Mini-Bounty")
	grant_slice(sim, C, 0, math.ceil(LAND * 0.45)) -- C overtakes A to #1 with 45%
	sim.tick = 1910
	sim:_bounty_tick()
	local promoted = sim:get_bounty(C)
	expect(
		promoted ~= nil and promoted.kind == Ev.BOUNTY_LEADER and promoted.level == 2 and promoted.expires_tick == 0,
		"Traitor rising to #1 at 45% promotes cleanly to L2 Hegemony"
	)
end

-- =============================================================================================
print("3. High-water mark anti-farming (border ping-pong yields 0 gold)")
do
	local sim = make_sim()
	local Boss = make_owner(sim, "Boss")
	local Att = make_owner(sim, "Hunter")
	local t28 = math.ceil(LAND * 0.28)
	local step = math.max(1, math.floor(LAND * 0.01))

	grant_slice(sim, Boss, 0, t28)
	grant_slice(sim, Att, math.floor(LAND * 0.70), math.floor(LAND * 0.05))
	sim.tick = 1800
	sim:_bounty_tick()
	local b = sim:get_bounty(Boss)
	expect(b ~= nil and b.low_tiles == sim.o_tiles[Boss], "initial high-water mark equals Boss tile count")

	-- Att takes 1% of map -> drops Boss strictly below low_tiles by 1% -> pays 1 wear-down step (4% of 250K = 10K).
	sim.tick = 1810
	local g0 = sim.o_gold[Att]
	grant_slice(sim, Att, 0, step)
	local g1 = sim.o_gold[Att]
	expect(g1 - g0 == 10000, "first genuine 1% drop pays 10K wear-down gold (" .. tostring(g1 - g0) .. ")")

	-- Border ping-pong: Boss retakes those exact tiles, then Att takes them AGAIN within 60 s -> ZERO gold!
	sim.tick = 1820
	grant_slice(sim, Boss, 0, step)
	sim.tick = 1830
	grant_slice(sim, Att, 0, step)
	expect(sim.o_gold[Att] == g1, "retaking the same 1% border tiles pays 0 gold (anti ping-pong)")

	-- Taking a NEW deeper 1% below low_tiles -> pays another 10K!
	sim.tick = 1840
	grant_slice(sim, Att, step, step)
	expect(sim.o_gold[Att] == g1 + 10000, "pushing 1% deeper below low_tiles pays another 10K")

	-- Wear-down gold is strictly capped at 40% of pool (100K on a 250K pool).
	sim.tick = 1850
	grant_slice(sim, Att, step * 2, step * 12)
	expect(sim.o_gold[Att] - g0 == 100000, "live wear-down gold caps at exactly 40% of pool (100K)")
end

-- =============================================================================================
print("4. Anti-abuse: allies, teammates, and self NEVER earn contribution or bounty rewards")
do
	local sim = make_sim(2) -- 2 teams
	local Boss = make_owner(sim, "Boss")
	local Mate = make_owner(sim, "Teammate")
	local Ally = make_owner(sim, "Ally")
	local Enemy = make_owner(sim, "Enemy")
	sim:assign_teams()
	-- Force Boss & Mate on Team 1; Ally & Enemy on Team 2.
	sim.o_team[Boss] = 1
	sim.o_team[Mate] = 1
	sim.o_team[Ally] = 2
	sim.o_team[Enemy] = 2
	sim:form_alliance(Boss, Ally)

	local t26 = math.ceil(LAND * 0.26)
	local step = math.max(1, math.floor(LAND * 0.01))
	grant_slice(sim, Boss, 0, t26)
	grant_slice(sim, Mate, math.floor(LAND * 0.50), step)
	grant_slice(sim, Ally, math.floor(LAND * 0.60), step)
	grant_slice(sim, Enemy, math.floor(LAND * 0.70), step)
	sim.tick = 1800
	sim:_bounty_tick()
	expect(sim:get_bounty(Boss) ~= nil, "team-mode hegemony bounty activates on Boss")

	-- Teammate and Ally take land from Boss -> 0 gold and 0 contribution!
	sim.tick = 1810
	grant_slice(sim, Mate, 0, step * 2)
	grant_slice(sim, Ally, step * 2, step * 2)
	expect(sim.o_gold[Mate] == 0 and sim.o_gold[Ally] == 0, "teammate and ally earn 0 wear-down gold")

	-- Enemy takes 1 tile and eliminates Boss -> ONLY Enemy collects; Mate & Ally get 0!
	clear_deltas(sim)
	sim.tick = 1820
	grant_slice(sim, Enemy, step * 4, step)
	sim:_eliminate(Boss, Enemy)
	local evs = bounty_events(sim)
	expect(#evs == 1 and evs[1][2] == Ev.BOUNTY_CLAIMED, "elimination triggers BOUNTY_CLAIMED")
	local winners = evs[1][8]
	expect(#winners == 1 and winners[1][1] == Enemy, "only Enemy wins; teammate and ally completely excluded")
	expect(sim.o_gold[Mate] == 0 and sim.o_gold[Ally] == 0, "teammate and ally still have 0 gold after settlement")
end

-- =============================================================================================
print("5. Topple (lost #1 & < threshold - 5%) and Top-3 proportional split (>= 15% min share)")
do
	local sim = make_sim()
	local Boss = make_owner(sim, "Boss")
	local C1 = make_owner(sim, "Hunter1")
	local C2 = make_owner(sim, "Hunter2")
	local C3 = make_owner(sim, "Hunter3")
	local C4 = make_owner(sim, "TinyLeech")

	-- Boss has 27% (L1: 250K pool -> 60% topple = 150K gold, 400 Stars, 8 Merit).
	local t27 = math.ceil(LAND * 0.27)
	grant_slice(sim, Boss, 0, t27)
	-- C1 starts with 19% so taking a slice pushes C1 past Boss to #1.
	grant_slice(sim, C1, math.floor(LAND * 0.40), math.floor(LAND * 0.19))
	grant_slice(sim, C2, math.floor(LAND * 0.65), 100)
	grant_slice(sim, C3, math.floor(LAND * 0.70), 100)
	grant_slice(sim, C4, math.floor(LAND * 0.75), 100)

	sim.tick = 1800
	sim:_bounty_tick()
	expect(sim:get_bounty(Boss) ~= nil and sim:get_bounty(Boss).level == 1, "Boss holds L1 bounty")

	-- Four attackers carve 9% off Boss (dropping Boss from 27% -> 18%, which is < 25% - 5% = 20%, and C1 is now #1!):
	-- Shares: C1 takes 450, C2 takes 300, C3 takes 200, C4 takes 50 (5% < 15% min -> excluded!).
	local total_carve = math.ceil(LAND * 0.09)
	local s1 = math.floor(total_carve * 0.45)
	local s2 = math.floor(total_carve * 0.30)
	local s3 = math.floor(total_carve * 0.20)
	local s4 = total_carve - s1 - s2 - s3 -- ~5% (< 15% threshold!)
	sim.tick = 1810
	grant_slice(sim, C1, 0, s1)
	grant_slice(sim, C2, s1, s2)
	grant_slice(sim, C3, s1 + s2, s3)
	grant_slice(sim, C4, s1 + s2 + s3, s4)

	local g1_pre, g2_pre, g3_pre, g4_pre = sim.o_gold[C1], sim.o_gold[C2], sim.o_gold[C3], sim.o_gold[C4]
	clear_deltas(sim)
	sim.tick = 1820
	sim:_bounty_tick()

	local evs = bounty_events(sim)
	local claimed = nil
	for _, e in evs do
		if e[2] == Ev.BOUNTY_CLAIMED and e[3] == Boss then
			claimed = e
			break
		end
	end
	expect(claimed ~= nil, "Boss losing #1 and dropping below 20% triggers BOUNTY_CLAIMED")
	expect(sim:get_bounty(Boss) == nil, "Boss bounty removed after topple")
	local winners = claimed[8]
	expect(#winners == 3, "Top 3 contributors (>= 15% share) rewarded; 5% leech excluded")
	expect(winners[1][1] == C1 and winners[2][1] == C2 and winners[3][1] == C3, "sorted strictly by contribution score")

	local sum_g, sum_s, sum_m = 0, 0, 0
	for _, w in winners do
		expect(w[2] >= 0 and w[3] >= 0 and w[4] >= 0, "no negative shares")
		sum_g += w[2]
		sum_s += w[3]
		sum_m += w[4]
	end
	expect(sum_g == 150000, "Top-3 gold shares sum to exact 60% topple pool (150K, got " .. tostring(sum_g) .. ")")
	expect(sum_s == 400, "Top-3 Stars sum to exact 400 (" .. tostring(sum_s) .. ")")
	expect(sum_m == 8, "Top-3 Merit sums to exact 8 (" .. tostring(sum_m) .. ")")
	expect(
		sim.o_gold[C1] - g1_pre == winners[1][2]
			and sim.o_gold[C2] - g2_pre == winners[2][2]
			and sim.o_gold[C3] - g3_pre == winners[3][2]
			and sim.o_gold[C4] == g4_pre,
		"exact gold credited to C1..C3 and 0 topple gold to excluded C4"
	)
end

-- =============================================================================================
print("6. Survival bonus ('Rey Intocable') at 120s continuously (once per tier) + victory bonus")
do
	local sim = make_sim()
	local King = make_owner(sim, "King")
	local t26 = math.ceil(LAND * 0.26)
	grant_slice(sim, King, 0, t26)

	sim.tick = 1800
	sim:_bounty_tick()
	expect(sim:get_bounty(King) ~= nil and sim:get_bounty(King).level == 1, "King activates L1 at t=1800")

	-- At 119 s (t=2990): not yet.
	clear_deltas(sim)
	sim.tick = 2990
	sim:_bounty_tick()
	expect(#bounty_events(sim) == 0 and sim.o_gold[King] == 0, "no survival bonus before 120 s")

	-- At 120 s (t=3000): +20% of 250K = 50K gold + 600 Stars + 15 Merit!
	sim.tick = 3000
	sim:_bounty_tick()
	local evs = bounty_events(sim)
	expect(#evs == 1 and evs[1][2] == Ev.BOUNTY_SURVIVED and evs[1][3] == King, "Rey Intocable triggers at 120 s")
	expect(sim.o_gold[King] == 50000, "L1 survival bonus pays +20% of 250K = 50K gold")
	expect(
		evs[1][8][1][1] == King and evs[1][8][1][3] == 600 and evs[1][8][1][4] == 15,
		"survival event carries 600 Stars and 15 Merit"
	)

	-- Holding another 120 s at the SAME tier L1 must NOT re-award!
	clear_deltas(sim)
	sim.tick = 4200
	sim:_bounty_tick()
	expect(#bounty_events(sim) == 0 and sim.o_gold[King] == 50000, "once per tier: L1 does not pay a second time")

	-- Upgrade to L2 (39%) after already claiming L1 survival -> hold timer resets (cannot insta-claim L2).
	local t39 = math.ceil(LAND * 0.39)
	grant_slice(sim, King, t26, t39 - t26)
	sim.tick = 4210
	sim:_bounty_tick()
	clear_deltas(sim)
	sim.tick = 4220
	sim:_bounty_tick()
	expect(#bounty_events(sim) == 0 and sim.o_gold[King] == 50000, "cannot bank idle L1 time to insta-claim L2 survival")
	-- Winning the match with L2 still awards L2 survival bonus (+20% of 600K = 120K gold)!
	clear_deltas(sim)
	sim:_game_over(King, Defs.OVER_DOMINATION)
	local win_evs = bounty_events(sim)
	expect(#win_evs == 1 and win_evs[1][2] == Ev.BOUNTY_SURVIVED and win_evs[1][5] == 2, "winning with L2 awards L2 Rey Intocable")
	expect(sim.o_gold[King] == 50000 + 120000, "L2 victory bonus adds +120K gold")
end

-- =============================================================================================
print("7. Snapshot + Protocol + GameState mirror + Stars + FairCrates + DailyQuests + Locale")
do
	local sim = make_sim()
	local Boss = make_owner(sim, "Emperor")
	local Hero = make_owner(sim, "Hero")
	local tr = Stars.Tracker.new(sim)
	tr:watch(Boss)
	tr:watch(Hero)
	tr:step({})

	grant_slice(sim, Boss, 0, math.ceil(LAND * 0.39))
	grant_slice(sim, Hero, math.floor(LAND * 0.60), math.floor(LAND * 0.05))
	sim.tick = 1800
	sim:_bounty_tick()

	-- Snapshot encode/decode via Protocol -> GameState
	local snap_buf = Protocol.encode_snapshot(sim:snapshot())
	local snap_dec = Protocol.decode_snapshot(snap_buf)
	local gs = GameState.new(map)
	gs:load_snapshot(snap_dec)
	local gb = gs:get_bounty(Boss)
	expect(gb ~= nil and gb.kind == Ev.BOUNTY_LEADER and gb.level == 2 and gb.pool_gold == 600000, "snapshot round-trip preserves active bounty")

	-- Delta encode/decode via Protocol -> GameState + Stars.Tracker
	local fired_action = -1
	gs.bounty_changed:Connect(function(action)
		fired_action = action
	end)
	clear_deltas(sim)
	sim.tick = 3000 -- 5 minutes of play (> 4 min minimum for Stars & FairCrates)
	grant_slice(sim, Hero, 0, math.floor(LAND * 0.02))
	sim:_eliminate(Boss, Hero)
	local delta = { t = sim.tick, tiles = sim.d_tiles, flags = sim.d_flags, ev = sim.d_ev }
	local d_buf = Protocol.encode_delta(delta, nil, sim.W)
	local d_dec = Protocol.decode_delta(d_buf)
	gs:apply_delta(d_dec)
	tr:step(d_dec.ev)
	expect(fired_action == Ev.BOUNTY_CLAIMED and gs:get_bounty(Boss) == nil, "delta round-trip clears bounty and fires bounty_changed")

	local res = tr:result(Hero)
	expect(res.bounty_stars == 900 and res.bounty_merit == 15 and res.bounties_collected == 1, "Stars.Tracker records L2 bounty Stars/Merit")
	local pay_pub = Stars.payout(res, "public", false)
	local pay_solo = Stars.payout(res, "solo2", false)
	local function get_line(p, k)
		for _, l in p.lines do
			if l[1] == k then
				return l[2]
			end
		end
		return 0
	end
	expect(get_line(pay_pub, "bounty") == 900, "public payout pays full 900 bounty Stars")
	expect(get_line(pay_solo, "bounty") == 450, "solo payout pays 50% (450 bounty Stars)")

	-- FairCrates & DailyQuests integration
	local merit_pts, _reason = FairCrates.evaluate_match(res, "public")
	expect(merit_pts >= 15, "FairCrates includes bounty_merit in match Merit (" .. tostring(merit_pts) .. ")")
	local dq = DailyQuests.extract_match_deltas(res)
	expect(dq.bounties == 1, "DailyQuests extracts bounties delta")

	-- Locale ES / EN checks
	Locale.set_lang("es")
	expect(Locale.t("bounty_lvl_1") == "Amenaza" and Locale.t("bounty_lvl_3") == "Emperador Objetivo", "Spanish bounty titles")
	Locale.set_lang("en")
	expect(Locale.t("bounty_lvl_1") == "Threat" and Locale.t("bounty_lvl_3") == "Target Emperor", "English bounty titles")
	Locale.set_lang(nil)
end

-- =============================================================================================
print("8. Match-wide economic sanity cap (MATCH_GOLD_CAP)")
do
	local sim = make_sim()
	local A = make_owner(sim, "A")
	local B = make_owner(sim, "B")
	grant_slice(sim, A, 0, math.ceil(LAND * 0.52))
	grant_slice(sim, B, math.floor(LAND * 0.60), 100)
	sim.bounty_gold_paid_total = SimBounty.MATCH_GOLD_CAP - 50000
	sim.tick = 1800
	sim:_bounty_tick()
	sim.tick = 1810
	grant_slice(sim, B, 0, 200)
	sim:_eliminate(A, B)
	expect(sim.bounty_gold_paid_total == SimBounty.MATCH_GOLD_CAP, "total bounty gold never exceeds MATCH_GOLD_CAP")
	expect(sim.o_gold[B] == 50000, "payout clamps cleanly to remaining cap headroom")
end

print(string.format("sim_bounty: %d/%d passed", total - fails, total))
if fails > 0 then
	error(string.format("sim_bounty: %d failures", fails))
end
