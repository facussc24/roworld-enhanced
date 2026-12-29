--!native
-- Organic Anti-Snowball Bounty System (docs/BOUNTY_SYSTEM_SPEC.md).
-- Mixin of the flattened Sim class, installed after SimArsenal (see Sim.luau).
--
-- Two deterministic bounty sources:
--   1. Hegemony Bounty (Ev.BOUNTY_LEADER = 0): activates on the #1 leader (or at most ONE
--      active Hegemony bounty per dominant team in team games, migrating cleanly when another
--      teammate becomes the team's largest member) after 180 s (1800 ticks) of PHASE_PLAYING at
--      25% / 38% / 50% of habitable land, with -3% hysteresis to prevent border flicker.
--   2. Traitor Mini-Bounty (Ev.BOUNTY_TRAITOR = 1): 90 s (900 ticks) bounty upon hostile alliance
--      betrayal (Ev.TRAITOR) for nations holding >= 1% habitable land. Never downgrades an active
--      Hegemony bounty and respects a 180 s per-owner re-arm cooldown.
--
-- Anti-abuse guarantees:
--   * Allies, teammates (even disconnected ones), tribes, and same-owner never accumulate
--     contribution or receive bounty gold/Stars/Shards.
--   * High-water mark (`low_tiles`) lowers on ALL losses (including self-nuke / invalid attacker)
--     so live wear-down gold (up to 40% of pool) only pays when valid enemies push strictly below
--     the 60 s low-water mark (blocking border ping-pong and 1-tile sniping).
--   * Per-owner cooldown (90 s after Hegemony settlement, 180 s for Traitor) blocks topple
--     ping-pong farming.
--   * Topple (loses #1 AND drops below threshold - 5%) or elimination distributes 60% of the pool
--     (capped by remaining pool & match economic cap) plus Stars/Shards proportionally among up to
--     Top 3 valid contributors from the last 90 s (>= 15% share) with exact integer rounding.
--   * Survival bonus ("Rey Intocable"): holding #1 continuously at/above threshold - hysteresis for
--     120 s (or winning the match with it active) awards +20% of tier pool gold + 600 Stars /
--     15 Shards once per tier.

local Defs = require("./Defs")
local Ev = require("./Ev")

local SimBounty = {}

SimBounty.TICK_RATE = Defs.TICK_RATE -- 10 Hz
SimBounty.MIN_PLAYING_TICKS = 180 * Defs.TICK_RATE -- 1800 ticks (3 min)
SimBounty.TRAITOR_DURATION_TICKS = 90 * Defs.TICK_RATE -- 900 ticks (90 s)
SimBounty.TRAITOR_COOLDOWN_TICKS = 180 * Defs.TICK_RATE -- 1800 ticks (3 min)
SimBounty.TRAITOR_MIN_SHARE = 0.01 -- >= 1% habitable land to trigger Traitor Mini-Bounty
SimBounty.HEGEMONY_COOLDOWN_TICKS = 90 * Defs.TICK_RATE -- 900 ticks (90 s) after topple/elim
SimBounty.CONTRIB_WINDOW_TICKS = 90 * Defs.TICK_RATE -- 900 ticks (90 s)
SimBounty.CONTRIB_BUCKET_TICKS = 10 -- 1 s buckets for O(1) rolling window
SimBounty.HWM_WINDOW_TICKS = 60 * Defs.TICK_RATE -- 600 ticks (60 s)
SimBounty.SURVIVE_TICKS = 120 * Defs.TICK_RATE -- 1200 ticks (120 s)
SimBounty.EX_LEADER_GRACE_TICKS = 90 * Defs.TICK_RATE -- 900 ticks (90 s)

SimBounty.HYSTERESIS = 0.03 -- -3% hysteresis against border flicker
SimBounty.TOPPLE_MARGIN = 0.05 -- threshold - 5% triggers topple when no longer #1
SimBounty.WEAR_SHARE = 0.40 -- up to 40% of pool via live wear-down
SimBounty.WEAR_STEP_LAND = 0.01 -- 1% of habitable land per high-water-mark step
SimBounty.WEAR_STEP_SHARE = 0.04 -- 4% of pool per 1% map step (10 steps = 40% wear cap)
SimBounty.TOPPLE_GOLD_SHARE = 0.60 -- 60% of pool on topple / elimination
SimBounty.SURVIVE_GOLD_SHARE = 0.20 -- +20% of tier pool on "Rey Intocable"
SimBounty.SURVIVE_STARS = 600
SimBounty.SURVIVE_MERIT = 15
SimBounty.MIN_CONTRIB_SHARE = 0.15 -- minimum 15% share of 90 s contributions to collect
SimBounty.MAX_WINNERS = 3
SimBounty.STRUCT_HIT_WEIGHT = 40 -- full-size tile equivalents per structure level hit
SimBounty.MATCH_GOLD_CAP = 4_000_000 -- total bounty gold cap per match (anti-hyperinflation)

export type TierDef = {
	threshold: number,
	pool_gold: number,
	stars: number,
	merit: number,
}

SimBounty.TIERS = {
	[1] = { threshold = 0.25, pool_gold = 250000, stars = 400, merit = 8 },
	[2] = { threshold = 0.38, pool_gold = 600000, stars = 900, merit = 15 },
	[3] = { threshold = 0.50, pool_gold = 1200000, stars = 1500, merit = 25 },
} :: { [number]: TierDef }

SimBounty.TRAITOR_TIER = {
	threshold = 0.0,
	pool_gold = 150000,
	stars = 250,
	merit = 5,
} :: TierDef

export type BountyRecord = {
	target: number,
	kind: number, -- Ev.BOUNTY_LEADER (0) | Ev.BOUNTY_TRAITOR (1)
	level: number, -- 1..3 for leader; 1 for traitor
	started_tick: number,
	tier_hold_tick: number,
	lost_lead_tick: number, -- -1 while #1; tick when #1 was lost
	expires_tick: number, -- 0 for leader; absolute tick for traitor
	pool_gold: number,
	wear_paid: number,
	paid_gold: number,
	low_tiles: number,
	low_tick: number,
	last_hit_tick: number,
	buckets: { [number]: { [number]: number } }, -- slot (tick // 10) -> { [attacker] = score }
	min_slot: number,
}

local KIND_LEADER = Ev.BOUNTY_LEADER
local KIND_TRAITOR = Ev.BOUNTY_TRAITOR
local ACTION_SET = Ev.BOUNTY_SET
local ACTION_CLEAR = Ev.BOUNTY_CLEAR
local ACTION_CLAIMED = Ev.BOUNTY_CLAIMED
local ACTION_SURVIVED = Ev.BOUNTY_SURVIVED
local EMPTY_WINNERS: { { number } } = table.freeze({}) :: any

local function tier_for(kind: number, level: number): TierDef
	if kind == KIND_TRAITOR then
		return SimBounty.TRAITOR_TIER
	end
	return SimBounty.TIERS[level] or SimBounty.TIERS[1]
end
SimBounty.tier_for = tier_for

local function level_for_share(share: number): number
	if share >= SimBounty.TIERS[3].threshold then
		return 3
	elseif share >= SimBounty.TIERS[2].threshold then
		return 2
	elseif share >= SimBounty.TIERS[1].threshold then
		return 1
	end
	return 0
end
SimBounty.level_for_share = level_for_share

function SimBounty.install(C: any)
	function C._init_bounty(self: any)
		--- Active bounties keyed by target owner_id.
		self.bounty = {} :: { [number]: BountyRecord }
		--- In team mode: team_id -> target owner_id holding that team's single Hegemony bounty.
		self._bounty_team = {} :: { [number]: number }
		--- Count of currently active bounties (O(1) fast-path guard in SimState.set_owner).
		self._bounty_active_n = 0
		--- Cached 1% habitable land step size (O(1) hot-path wear-down threshold).
		self._bounty_step_tiles = math.max(1, math.floor(self:_bounty_land_total() * SimBounty.WEAR_STEP_LAND))
		--- Highest Hegemony tier for which each owner already earned "Rey Intocable".
		self.bounty_survived_level = {} :: { [number]: number }
		--- Per-owner Hegemony re-arm cooldown tick (anti topple ping-pong).
		self.bounty_cooldown = {} :: { [number]: number }
		--- Per-owner Traitor mini-bounty re-arm cooldown tick (anti repeat traitor farming).
		self.traitor_bounty_cooldown = {} :: { [number]: number }
		--- Total bounty gold paid across the entire match (bounded by MATCH_GOLD_CAP).
		self.bounty_gold_paid_total = 0
	end

	--- Habitable land count denominator (matches SimState.land_share / WorldMap.land_count).
	function C._bounty_land_total(self: any): number
		local map = self.map
		if map == nil then
			return 1
		end
		local n = map.land_count or map.contestable_count or 1
		return if n > 0 then n else 1
	end

	--- Current tile count measured by `b`: combined team tiles in team-mode Hegemony, else owner tiles.
	function C._bounty_measure_tiles(self: any, target: number, kind: number): number
		if kind == KIND_LEADER and self.team_mode and self.o_team[target] ~= 0 then
			local tv = self.o_team[target]
			local sums = self:team_tiles()
			return sums[tv] or self.o_tiles[target]
		end
		return self.o_tiles[target]
	end

	--- Resolves the active bounty covering `victim`: direct bounty first, else victim's team Hegemony bounty.
	function C._bounty_for_victim(self: any, victim: number): BountyRecord?
		local b = self.bounty[victim]
		if b ~= nil then
			return b
		end
		if self.team_mode then
			local tv = self.o_team[victim]
			if tv ~= 0 then
				local tid = self._bounty_team[tv]
				if tid ~= nil then
					return self.bounty[tid]
				end
			end
		end
		return nil
	end

	--- True if `attacker` is allowed to earn contribution / bounty rewards against `victim`.
	--- Strictly excludes self, dead owners, tribes, allies, and teammates (even disconnected teammates).
	function C._bounty_valid_attacker(self: any, victim: number, attacker: number): boolean
		if attacker <= 0 or attacker > self.owner_total or attacker == victim then
			return false
		end
		if self.o_alive[attacker] == 0 then
			return false
		end
		if self.o_kind[attacker] == Defs.KIND_TRIBE then
			return false
		end
		if self:allied(attacker, victim) then
			return false
		end
		local tv = self.o_team[victim]
		if tv ~= 0 and tv == self.o_team[attacker] then
			return false
		end
		return true
	end

	--- Credits up to `want` gold to `id` within the match-wide economic sanity cap; returns amount paid.
	function C._bounty_pay_gold(self: any, id: number, want: number, with_popup: boolean): number
		local avail = SimBounty.MATCH_GOLD_CAP - self.bounty_gold_paid_total
		local amt = math.floor(math.min(want, avail))
		if amt <= 0 or id <= 0 or self.o_alive[id] == 0 then
			return 0
		end
		self.bounty_gold_paid_total += amt
		local tile = if with_popup then self:centre_tile(id) else nil
		if tile ~= nil and tile < 0 then
			tile = nil
		end
		self:add_bonus_gold(id, amt, tile)
		self._force_stats = true
		return amt
	end

	--- Creates and registers a fresh bounty record on `target` (caller emits Ev.BOUNTY).
	function C._bounty_create(self: any, target: number, kind: number, level: number, expires_tick: number): BountyRecord
		local td = tier_for(kind, level)
		local slot = self.tick // SimBounty.CONTRIB_BUCKET_TICKS
		local rec: BountyRecord = {
			target = target,
			kind = kind,
			level = level,
			started_tick = self.tick,
			tier_hold_tick = self.tick,
			lost_lead_tick = -1,
			expires_tick = expires_tick,
			pool_gold = td.pool_gold,
			wear_paid = 0,
			paid_gold = 0,
			low_tiles = self:_bounty_measure_tiles(target, kind),
			low_tick = self.tick,
			last_hit_tick = -100000,
			buckets = {},
			min_slot = slot,
		}
		if self.bounty[target] == nil then
			self._bounty_active_n += 1
		end
		self.bounty[target] = rec
		if kind == KIND_LEADER and self.team_mode and self.o_team[target] ~= 0 then
			self._bounty_team[self.o_team[target]] = target
		end
		return rec
	end

	--- Removes an active bounty record from `target` cleanly.
	function C._bounty_remove(self: any, target: number)
		local old = self.bounty[target]
		if old ~= nil then
			self.bounty[target] = nil
			self._bounty_active_n = math.max(0, self._bounty_active_n - 1)
			if old.kind == KIND_LEADER and self.team_mode then
				local tv = self.o_team[target]
				if tv ~= 0 and self._bounty_team[tv] == target then
					self._bounty_team[tv] = nil
				end
			end
		end
	end

	--- Migrates an existing team-mode Hegemony bounty from teammate `old_id` to new largest teammate `new_id`,
	--- preserving accumulated pool, wear, hold timer, and contributor buckets (zero duplicate team bounties).
	function C._bounty_migrate_team(self: any, old_id: number, new_id: number, b: BountyRecord)
		if old_id == new_id then
			return
		end
		-- If new_id held a Traitor mini-bounty, replace it cleanly with the team's Hegemony bounty.
		if self.bounty[new_id] ~= nil then
			self:_bounty_remove(new_id)
		end
		self.bounty[old_id] = nil
		b.target = new_id
		b.lost_lead_tick = -1
		self.bounty[new_id] = b
		local tv = self.o_team[new_id]
		if tv ~= 0 then
			self._bounty_team[tv] = new_id
		end
		self:ev({ Ev.BOUNTY, ACTION_CLEAR, old_id, KIND_LEADER, 0, 0, 0, EMPTY_WINNERS })
		self:ev({ Ev.BOUNTY, ACTION_SET, new_id, KIND_LEADER, b.level, b.pool_gold, 0, EMPTY_WINNERS })
	end

	--- Records O(1) attacker contribution weight into the 90 s rolling bucket window.
	function C._bounty_add_contrib(self: any, b: BountyRecord, attacker: number, weight: number)
		if weight <= 0 then
			return
		end
		local slot = self.tick // SimBounty.CONTRIB_BUCKET_TICKS
		if slot < b.min_slot then
			b.min_slot = slot
		end
		local buck = b.buckets[slot]
		if buck == nil then
			buck = {}
			b.buckets[slot] = buck
		end
		buck[attacker] = (buck[attacker] or 0) + weight
		b.last_hit_tick = self.tick
	end

	--- Picks the top valid contributor from the most recent ~10 s of buckets (prevents 1-tile wear sniping).
	function C._bounty_recent_leader(self: any, b: BountyRecord, fallback: number): number
		local cur_slot = self.tick // SimBounty.CONTRIB_BUCKET_TICKS
		local from_slot = math.max(b.min_slot, cur_slot - 10)
		local scores: { [number]: number } = {}
		local best_id, best_sc = fallback, -1.0
		for s = from_slot, cur_slot do
			local buck = b.buckets[s]
			if buck ~= nil then
				for att, w in buck do
					if w > 0 and self:_bounty_valid_attacker(b.target, att) then
						local ns = (scores[att] or 0.0) + w
						scores[att] = ns
						if ns > best_sc or (ns == best_sc and att < best_id) then
							best_id, best_sc = att, ns
						end
					end
				end
			end
		end
		return best_id
	end

	--- Prunes expired (> 90 s) contribution buckets in O(1) amortized time.
	function C._bounty_prune_buckets(self: any, b: BountyRecord)
		local cutoff = (self.tick - SimBounty.CONTRIB_WINDOW_TICKS) // SimBounty.CONTRIB_BUCKET_TICKS
		if cutoff <= b.min_slot then
			return
		end
		for s = b.min_slot, cutoff - 1 do
			b.buckets[s] = nil
		end
		b.min_slot = cutoff
	end

	-- =========================================================================================
	-- Event hooks (called from SimState / SimStructures / SimNukes / SimArsenal / Sim)
	-- =========================================================================================

	--- Hook called in O(1) whenever `victim` loses `count` (default 1) tile(s) to `attacker`.
	--- Accumulates contribution and evaluates live wear-down gold via high-water mark (`low_tiles`).
	function C._bounty_on_tile_loss(self: any, victim: number, attacker: number, count: number?)
		if self.phase ~= Defs.PHASE_PLAYING then
			return
		end
		local b = self:_bounty_for_victim(victim)
		if b == nil then
			return
		end
		local cur = self:_bounty_measure_tiles(b.target, b.kind)
		if not self:_bounty_valid_attacker(b.target, attacker) then
			-- Lower high-water mark on self-nuke / ally / teammate loss so a later 1-tile enemy hit
			-- cannot snipe wear-down gold for non-enemy land losses.
			if cur < b.low_tiles then
				b.low_tiles = cur
				b.low_tick = self.tick
			end
			return
		end
		local n = count or 1
		if n <= 0 then
			return
		end
		-- Weight in full-size tile equivalents for consistent cross-map scaling.
		local k_area = if self.R ~= nil then (self.R.K_AREA or 1.0) else 1.0
		self:_bounty_add_contrib(b, attacker, n * k_area)

		-- High-water mark wear-down gold: only pays when target reaches a strictly lower mark
		-- by >= 1% of habitable land (blocking border ping-pong farming).
		local step_tiles = self._bounty_step_tiles
			or math.max(1, math.floor(self:_bounty_land_total() * SimBounty.WEAR_STEP_LAND))
		if cur <= b.low_tiles - step_tiles then
			local steps = (b.low_tiles - cur) // step_tiles
			b.low_tiles -= steps * step_tiles
			b.low_tick = self.tick
			local wear_cap = math.floor(b.pool_gold * SimBounty.WEAR_SHARE)
			local wear_left = math.max(0, wear_cap - b.wear_paid)
			local pool_left = math.max(0, b.pool_gold - b.paid_gold)
			local want = math.floor(b.pool_gold * SimBounty.WEAR_STEP_SHARE) * steps
			local pay = math.min(want, wear_left, pool_left)
			if pay > 0 then
				local payee = self:_bounty_recent_leader(b, attacker)
				local paid = self:_bounty_pay_gold(payee, pay, false)
				if paid > 0 then
					b.wear_paid += paid
					b.paid_gold += paid
				end
			end
		end
	end

	--- Hook called in O(1) when `attacker` damages/destroys/captures `levels` of `victim`'s structure.
	function C._bounty_on_struct_hit(self: any, victim: number, attacker: number, levels: number?)
		if self.phase ~= Defs.PHASE_PLAYING then
			return
		end
		local b = self:_bounty_for_victim(victim)
		if b == nil or not self:_bounty_valid_attacker(b.target, attacker) then
			return
		end
		local lv = math.max(1, levels or 1)
		self:_bounty_add_contrib(b, attacker, lv * SimBounty.STRUCT_HIT_WEIGHT)
	end

	--- Hook called when `id` betrays an alliance (SimState.end_alliance).
	--- Activates a 90 s Traitor Mini-Bounty UNLESS `id` holds a Hegemony bounty, is below 1% land,
	--- or is still on Traitor re-arm cooldown (180 s).
	function C._bounty_on_traitor(self: any, id: number)
		if not self.bounty_on or self.phase ~= Defs.PHASE_PLAYING or id <= 0 or self.o_alive[id] == 0 or self.o_tiles[id] <= 0 then
			return
		end
		local land = self:_bounty_land_total()
		if self.o_tiles[id] < math.max(10, math.floor(land * SimBounty.TRAITOR_MIN_SHARE)) then
			return
		end
		local existing = self.bounty[id]
		if existing ~= nil then
			if existing.kind == KIND_LEADER then
				-- Keep the higher Hegemony bounty active (never downgrade to 90 s traitor mini-bounty).
				return
			end
			-- Already a traitor mini-bounty: refresh timer only (never reset paid_gold / pool).
			existing.expires_tick = self.tick + SimBounty.TRAITOR_DURATION_TICKS
			self:ev({
				Ev.BOUNTY,
				ACTION_SET,
				id,
				KIND_TRAITOR,
				1,
				existing.pool_gold,
				existing.expires_tick,
				EMPTY_WINNERS,
			})
			return
		end
		local cd = self.traitor_bounty_cooldown[id] or 0
		if self.tick < cd then
			return
		end
		self.traitor_bounty_cooldown[id] = self.tick + SimBounty.TRAITOR_COOLDOWN_TICKS
		local expires = self.tick + SimBounty.TRAITOR_DURATION_TICKS
		local b = self:_bounty_create(id, KIND_TRAITOR, 1, expires)
		self:ev({ Ev.BOUNTY, ACTION_SET, id, KIND_TRAITOR, 1, b.pool_gold, expires, EMPTY_WINNERS })
	end

	--- Computes Top-3 valid contributors from the last 90 s (>= 15% share) and settles the bounty.
	function C._bounty_settle(self: any, target: number, fallback_killer: number?)
		local b = self.bounty[target]
		if b == nil then
			return
		end
		self:_bounty_remove(target)
		if b.kind == KIND_LEADER then
			self.bounty_cooldown[target] = self.tick + SimBounty.HEGEMONY_COOLDOWN_TICKS
		end

		local cutoff = (self.tick - SimBounty.CONTRIB_WINDOW_TICKS) // SimBounty.CONTRIB_BUCKET_TICKS
		local cur_slot = self.tick // SimBounty.CONTRIB_BUCKET_TICKS
		local totals: { [number]: number } = {}
		local total_score = 0.0
		for s = math.max(b.min_slot, cutoff), cur_slot do
			local buck = b.buckets[s]
			if buck ~= nil then
				for att, w in buck do
					if w > 0 and self:_bounty_valid_attacker(target, att) then
						totals[att] = (totals[att] or 0.0) + w
						total_score += w
					end
				end
			end
		end

		if total_score <= 0.0 and fallback_killer ~= nil and self:_bounty_valid_attacker(target, fallback_killer) then
			totals[fallback_killer] = 1.0
			total_score = 1.0
		end

		if total_score <= 0.0 then
			self:ev({ Ev.BOUNTY, ACTION_CLEAR, target, b.kind, 0, 0, 0, EMPTY_WINNERS })
			return
		end

		-- Collect eligible attackers meeting the >= 15% contribution share threshold.
		local cands = {}
		for att, sc in totals do
			if sc / total_score >= SimBounty.MIN_CONTRIB_SHARE - 1e-9 then
				table.insert(cands, { id = att, score = sc })
			end
		end
		-- Fallback: if many small contributors all had < 15%, reward the single top contributor.
		if #cands == 0 then
			local best_id, best_sc = 0, -1.0
			for att, sc in totals do
				if sc > best_sc or (sc == best_sc and (best_id == 0 or att < best_id)) then
					best_id, best_sc = att, sc
				end
			end
			if best_id > 0 then
				table.insert(cands, { id = best_id, score = best_sc })
			end
		end

		-- Deterministic sort: highest score first, tie -> lower owner id.
		table.sort(cands, function(x, y)
			if x.score ~= y.score then
				return x.score > y.score
			end
			return x.id < y.id
		end)

		local n_win = math.min(#cands, SimBounty.MAX_WINNERS)
		if n_win == 0 then
			self:ev({ Ev.BOUNTY, ACTION_CLEAR, target, b.kind, 0, 0, 0, EMPTY_WINNERS })
			return
		end

		local top_sum = 0.0
		for i = 1, n_win do
			top_sum += cands[i].score
		end

		-- Payout totals: 60% of pool (capped by remaining pool & match economic cap) + full tier Stars/Shards.
		local td = tier_for(b.kind, b.level)
		local remaining_pool = math.max(0, b.pool_gold - b.paid_gold)
		local avail_cap = math.max(0, SimBounty.MATCH_GOLD_CAP - self.bounty_gold_paid_total)
		local total_gold = math.min(math.floor(b.pool_gold * SimBounty.TOPPLE_GOLD_SHARE), remaining_pool, avail_cap)
		local total_stars = td.stars
		local total_merit = td.merit

		-- Exact integer split: indices 2..n_win receive floored shares, #1 receives exact remainder
		-- so the Top-3 split always sums to 100% of the payout with zero negative rounding.
		local gold_shares = table.create(n_win, 0)
		local star_shares = table.create(n_win, 0)
		local merit_shares = table.create(n_win, 0)
		local g_used, s_used, m_used = 0, 0, 0
		for i = 2, n_win do
			local frac = cands[i].score / top_sum
			local gi = math.floor(total_gold * frac)
			local si = math.floor(total_stars * frac)
			local mi = math.floor(total_merit * frac)
			gold_shares[i] = gi
			star_shares[i] = si
			merit_shares[i] = mi
			g_used += gi
			s_used += si
			m_used += mi
		end
		gold_shares[1] = math.max(0, total_gold - g_used)
		star_shares[1] = math.max(0, total_stars - s_used)
		merit_shares[1] = math.max(0, total_merit - m_used)

		local winners: { { number } } = table.create(n_win)
		local total_paid_gold = 0
		for i = 1, n_win do
			local wid = cands[i].id
			local paid_g = self:_bounty_pay_gold(wid, gold_shares[i], true)
			total_paid_gold += paid_g
			winners[i] = { wid, paid_g, star_shares[i], merit_shares[i] }
		end
		b.paid_gold += total_paid_gold

		self:ev({ Ev.BOUNTY, ACTION_CLAIMED, target, b.kind, b.level, total_paid_gold, 0, winners })
	end

	--- Hook called from Sim._eliminate BEFORE alliances are dissolved.
	function C._bounty_on_eliminated(self: any, victim: number, killer: number)
		if self.bounty[victim] ~= nil then
			self:_bounty_settle(victim, killer)
		end
	end

	--- Awards "Rey Intocable" survival bonus once per Hegemony tier.
	function C._bounty_award_survival(self: any, b: BountyRecord)
		local target = b.target
		if b.kind ~= KIND_LEADER or self.o_alive[target] == 0 then
			return
		end
		local prev_lvl = self.bounty_survived_level[target] or 0
		if b.level <= prev_lvl then
			return
		end
		self.bounty_survived_level[target] = b.level
		b.tier_hold_tick = self.tick
		local td = tier_for(KIND_LEADER, b.level)
		local want_gold = math.floor(td.pool_gold * SimBounty.SURVIVE_GOLD_SHARE)
		local paid_g = self:_bounty_pay_gold(target, want_gold, true)
		local winners = { { target, paid_g, SimBounty.SURVIVE_STARS, SimBounty.SURVIVE_MERIT } }
		self:ev({ Ev.BOUNTY, ACTION_SURVIVED, target, KIND_LEADER, b.level, paid_g, 0, winners })
	end

	--- Hook called from Sim._game_over BEFORE Ev.GAME_OVER is emitted.
	function C._bounty_on_game_over(self: any, winner: number, reason: number?)
		if reason ~= nil and reason ~= Defs.OVER_DOMINATION and reason ~= Defs.OVER_TIME then
			return
		end
		if winner <= 0 then
			return
		end
		local b = self.bounty[winner]
		if b ~= nil and b.kind == KIND_LEADER then
			self:_bounty_award_survival(b)
		end
	end

	--- Finds the current #1 leader and their hegemony land share in O(owners) (zero tile scans).
	--- In team games, returns the dominant team's leading player and the team's combined share.
	function C._bounty_find_leader(self: any, land: number): (number, number, { number }?)
		local o_alive = self.o_alive
		local o_tiles = self.o_tiles
		local o_kind = self.o_kind
		local total = self.owner_total
		if self.team_mode and #self.team_names > 0 then
			local sums = self:team_tiles()
			local best_team, best_tt = 0, 0
			for t = 1, #sums do
				if sums[t] > best_tt then
					best_team, best_tt = t, sums[t]
				end
			end
			if best_team == 0 or best_tt <= 0 then
				return 0, 0.0, sums
			end
			local leader, lt = 0, -1
			local o_team = self.o_team
			for id = 1, total do
				if o_alive[id] == 1 and o_team[id] == best_team and o_tiles[id] > lt then
					leader, lt = id, o_tiles[id]
				end
			end
			return leader, best_tt / land, sums
		end
		local leader, lt = 0, 0
		for id = 1, total do
			if o_alive[id] == 1 and o_kind[id] ~= Defs.KIND_TRIBE and o_tiles[id] > lt then
				leader, lt = id, o_tiles[id]
			end
		end
		return leader, lt / land, nil
	end

	--- Periodic 1 Hz tick (called once every 10 Sim ticks in PHASE_PLAYING).
	--- Pure O(owners + active_bounties) with deterministic key iteration.
	function C._bounty_tick(self: any)
		if self.phase ~= Defs.PHASE_PLAYING then
			return
		end
		local tick = self.tick
		local land = self:_bounty_land_total()
		local leader_id, leader_share, team_sums = self:_bounty_find_leader(land)

		-- Deterministic sorted snapshot of currently active bounty target ids.
		if self._bounty_active_n > 0 then
			local active_ids = {}
			for tid in self.bounty do
				table.insert(active_ids, tid)
			end
			table.sort(active_ids)

			for _, tid in active_ids do
				local b = self.bounty[tid]
				if b == nil then
					continue
				end
				if self.o_alive[tid] == 0 or self.o_tiles[tid] <= 0 then
					self:_bounty_settle(tid, self.o_killer[tid])
					continue
				end

				-- Prune > 90 s contribution buckets & refresh 60 s high-water mark window.
				self:_bounty_prune_buckets(b)
				local cur_tiles = self:_bounty_measure_tiles(tid, b.kind)
				if tick - b.low_tick >= SimBounty.HWM_WINDOW_TICKS then
					if cur_tiles > b.low_tiles then
						b.low_tiles = cur_tiles
					end
					b.low_tick = tick
				end

				if b.kind == KIND_TRAITOR then
					if b.expires_tick > 0 and tick >= b.expires_tick then
						self:_bounty_remove(tid)
						self:ev({ Ev.BOUNTY, ACTION_CLEAR, tid, KIND_TRAITOR, 0, 0, 0, EMPTY_WINNERS })
					end
					continue
				end

				-- Team mode: if a teammate became the dominant team's largest member, migrate the
				-- team's single Hegemony bounty cleanly instead of spawning duplicate team bounties.
				if
					team_sums ~= nil
					and leader_id > 0
					and tid ~= leader_id
					and self.o_team[tid] ~= 0
					and self.o_team[tid] == self.o_team[leader_id]
				then
					self:_bounty_migrate_team(tid, leader_id, b)
					tid = leader_id
				end

				-- Hegemony bounty maintenance: share uses team share in team games, else owner share.
				local share: number
				if team_sums ~= nil and self.o_team[tid] ~= 0 then
					share = (team_sums[self.o_team[tid]] or 0) / land
				else
					share = self.o_tiles[tid] / land
				end
				local td = tier_for(KIND_LEADER, b.level)

				if tid ~= leader_id then
					-- Lost #1: check topple condition (< threshold - 5%).
					if share < td.threshold - SimBounty.TOPPLE_MARGIN then
						self:_bounty_settle(tid, nil)
						continue
					end
					if b.lost_lead_tick < 0 then
						b.lost_lead_tick = tick
					elseif tick - b.lost_lead_tick >= SimBounty.EX_LEADER_GRACE_TICKS then
						-- Peacefully overtaken without being pushed below topple threshold for 90 s.
						self:_bounty_remove(tid)
						self:ev({ Ev.BOUNTY, ACTION_CLEAR, tid, KIND_LEADER, 0, 0, 0, EMPTY_WINNERS })
						continue
					end
				else
					-- Currently #1: if reclaiming after losing #1, restart continuous 120 s survival clock.
					if b.lost_lead_tick >= 0 then
						b.lost_lead_tick = -1
						b.tier_hold_tick = tick
					end

					-- Check tier upgrade.
					local want = level_for_share(share)
					if want > b.level then
						local old_lvl = b.level
						local new_td = tier_for(KIND_LEADER, want)
						b.level = want
						b.pool_gold = new_td.pool_gold
						if (self.bounty_survived_level[tid] or 0) >= old_lvl then
							b.tier_hold_tick = tick
						end
						if cur_tiles > b.low_tiles then
							b.low_tiles = cur_tiles
							b.low_tick = tick
						end
						self:ev({ Ev.BOUNTY, ACTION_SET, tid, KIND_LEADER, b.level, b.pool_gold, 0, EMPTY_WINNERS })
					elseif
						share < td.threshold - SimBounty.HYSTERESIS
						and tick - b.last_hit_tick >= SimBounty.HWM_WINDOW_TICKS
					then
						-- Calm shrinkage below -3% hysteresis band (no active enemy siege in last 60 s).
						if b.level == 1 or share < SimBounty.TIERS[1].threshold - SimBounty.HYSTERESIS then
							self:_bounty_remove(tid)
							self:ev({ Ev.BOUNTY, ACTION_CLEAR, tid, KIND_LEADER, 0, 0, 0, EMPTY_WINNERS })
							continue
						else
							local down = math.max(1, want)
							if down < b.level then
								b.level = down
								b.pool_gold = math.max(b.paid_gold, tier_for(KIND_LEADER, down).pool_gold)
								self:ev({
									Ev.BOUNTY,
									ACTION_SET,
									tid,
									KIND_LEADER,
									b.level,
									b.pool_gold,
									0,
									EMPTY_WINNERS,
								})
							end
						end
					end

					-- "Rey Intocable": 120 s continuous #1 at/above threshold - hysteresis (once per tier).
					local cur_td = tier_for(KIND_LEADER, b.level)
					if
						share >= cur_td.threshold - SimBounty.HYSTERESIS
						and tick - b.tier_hold_tick >= SimBounty.SURVIVE_TICKS
					then
						self:_bounty_award_survival(b)
					end
				end
			end
		end

		-- Hegemony activation on #1 after 180 s of PHASE_PLAYING (respecting post-settlement cooldown).
		if leader_id <= 0 or self.playing_since < 0 or (tick - self.playing_since) < SimBounty.MIN_PLAYING_TICKS then
			return
		end
		if tick < (self.bounty_cooldown[leader_id] or 0) then
			return
		end
		local want_lvl = level_for_share(leader_share)
		if want_lvl <= 0 then
			return
		end
		-- Team mode: never spawn a second Hegemony bounty if this team already holds one.
		if team_sums ~= nil and self.o_team[leader_id] ~= 0 and self._bounty_team[self.o_team[leader_id]] ~= nil then
			return
		end
		local cur_b = self.bounty[leader_id]
		if cur_b == nil then
			local b = self:_bounty_create(leader_id, KIND_LEADER, want_lvl, 0)
			self:ev({ Ev.BOUNTY, ACTION_SET, leader_id, KIND_LEADER, want_lvl, b.pool_gold, 0, EMPTY_WINNERS })
		elseif cur_b.kind == KIND_TRAITOR then
			-- Promote active traitor mini-bounty to higher Hegemony bounty, keeping recent contributors.
			local new_td = tier_for(KIND_LEADER, want_lvl)
			cur_b.kind = KIND_LEADER
			cur_b.level = want_lvl
			cur_b.started_tick = tick
			cur_b.expires_tick = 0
			cur_b.tier_hold_tick = tick
			cur_b.lost_lead_tick = -1
			cur_b.pool_gold = new_td.pool_gold
			local cur_tiles = self:_bounty_measure_tiles(leader_id, KIND_LEADER)
			if cur_tiles > cur_b.low_tiles then
				cur_b.low_tiles = cur_tiles
				cur_b.low_tick = tick
			end
			if self.team_mode and self.o_team[leader_id] ~= 0 then
				self._bounty_team[self.o_team[leader_id]] = leader_id
			end
			self:ev({ Ev.BOUNTY, ACTION_SET, leader_id, KIND_LEADER, want_lvl, cur_b.pool_gold, 0, EMPTY_WINNERS })
		end
	end

	--- Query active bounty record for `id` (or nil).
	function C.get_bounty(self: any, id: number): BountyRecord?
		return self.bounty[id]
	end

	--- Compact deterministic snapshot rows sorted by target id:
	--- { target, kind, level, pool_gold, paid_gold, started_tick, expires_tick }.
	function C.bounty_rows(self: any): { { number } }
		local out = {}
		if self._bounty_active_n == 0 then
			return out
		end
		local ids = {}
		for tid in self.bounty do
			table.insert(ids, tid)
		end
		table.sort(ids)
		for _, tid in ids do
			local b = self.bounty[tid]
			if b ~= nil then
				table.insert(out, {
					b.target,
					b.kind,
					b.level,
					b.pool_gold,
					b.paid_gold,
					b.started_tick,
					b.expires_tick,
				})
			end
		end
		return out
	end
end

return SimBounty
