--!strict
-- Daily Quests System (DESIGN_PRINCIPLES.md & ROADMAP.md — D1/D7 Retention + Fair Play).
--
-- Deterministic UTC daily rotation of 3 missions. Completing missions rewards Stars + Merit Points
-- toward rare Free Merit Crates (Data/FairCrates). Zero Pay-to-Win.
local IS_ROBLOX = typeof(game) == "Instance"
local Locale: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else require("./Locale")

local DailyQuests = {}

DailyQuests.DAY_S = 86400
DailyQuests.COUNT = 3

export type QuestDef = {
	id: string,
	metric: string,
	locale_key: string,
	goal: number,
	stars: number,
	merit: number,
}

DailyQuests.POOL = {
	{ id = "dq_conquests", metric = "conquests", locale_key = "quest_conquests", goal = 3, stars = 1500, merit = 15 },
	{ id = "dq_cities", metric = "cities", locale_key = "quest_cities", goal = 4, stars = 1200, merit = 10 },
	{ id = "dq_ports", metric = "ports", locale_key = "quest_ports", goal = 3, stars = 1200, merit = 10 },
	{ id = "dq_pings", metric = "pings", locale_key = "quest_pings", goal = 2, stars = 1000, merit = 10 },
	{ id = "dq_survive", metric = "minutes", locale_key = "quest_survive", goal = 8, stars = 1500, merit = 15 },
	{ id = "dq_wins", metric = "wins", locale_key = "quest_wins", goal = 1, stars = 2500, merit = 25 },
	{ id = "dq_nukes", metric = "nukes", locale_key = "quest_nukes", goal = 2, stars = 1500, merit = 15 },
	{ id = "dq_bounties", metric = "bounties", locale_key = "quest_bounties", goal = 1, stars = 1800, merit = 18 },
} :: { QuestDef }

local BY_ID: { [string]: QuestDef } = {}
for _, q in DailyQuests.POOL do
	BY_ID[q.id] = q
end

function DailyQuests.day_id(unix_s: number?): number
	return math.floor((unix_s or os.time()) / DailyQuests.DAY_S)
end

function DailyQuests.get(id: any): QuestDef?
	return if type(id) == "string" then BY_ID[id] else nil
end

--- Deterministic Fisher-Yates pick of 3 distinct quests for UTC day `day`.
function DailyQuests.for_day(day: number): { QuestDef }
	local pool = table.clone(DailyQuests.POOL)
	local n = #pool
	local seed = (day * 2654435761 + 1013904223) % 4294967296
	local function next_u(): number
		seed = (seed * 1664525 + 1013904223) % 4294967296
		return seed
	end
	local out = {}
	local want = math.min(DailyQuests.COUNT, n)
	for i = 1, want do
		local j = i + (next_u() % (n - i + 1))
		pool[i], pool[j] = pool[j], pool[i]
		table.insert(out, pool[i])
	end
	return out
end

function DailyQuests.today(unix_s: number?): { QuestDef }
	return DailyQuests.for_day(DailyQuests.day_id(unix_s))
end

function DailyQuests.title(q: QuestDef): string
	return Locale.t(q.locale_key, q.goal)
end

--- Extract quest progress deltas from a validated match result table.
function DailyQuests.extract_match_deltas(result: any): { [string]: number }
	local d: { [string]: number } = {}
	if type(result) ~= "table" then
		return d
	end
	local conquests =
		math.max(0, math.floor(tonumber(result.conquests) or tonumber(result.kills) or tonumber(result.eliminations) or 0))
	if conquests > 0 then
		d.conquests = conquests
	end
	local mins = math.max(0, math.floor(tonumber(result.minutes) or ((tonumber(result.ticks) or 0) / 600)))
	if mins > 0 then
		d.minutes = math.min(mins, 30)
	end
	if result.won == true then
		d.wins = 1
	end
	local cities = math.max(0, math.floor(tonumber(result.cities_built) or tonumber(result.cities) or 0))
	if cities > 0 then
		d.cities = math.min(cities, 10)
	end
	local ports = math.max(0, math.floor(tonumber(result.ports_built) or tonumber(result.ports) or 0))
	if ports > 0 then
		d.ports = math.min(ports, 10)
	end
	local nukes = math.max(0, math.floor(tonumber(result.nukes_launched) or 0) + math.floor(tonumber(result.nukes_intercepted) or 0))
	if nukes > 0 then
		d.nukes = math.min(nukes, 10)
	end
	local bounties = math.max(
		0,
		math.floor(tonumber(result.bounties_collected) or 0) + math.floor(tonumber(result.bounties_survived) or 0)
	)
	if bounties > 0 then
		d.bounties = math.min(bounties, 5)
	end
	return d
end

return DailyQuests
