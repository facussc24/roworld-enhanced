--!nonstrict
-- CAMBIO PROPIO. Server only. Snapshot real accounts at the start of play.
-- A bot can have KIND_HUMAN, a name and an avatar. None is proof of a Player.
local Elo = {}
Elo.__index = Elo
local MIN_TICKS, ORDER_GAP, RECONNECT = 600, 100, 300 -- 10 ticks/s

function Elo.new(sim, seats)
	if sim.game_mode ~= "competitive" or sim.team_mode then return nil end
	local self = setmetatable({ start = sim.tick, rows = {}, byOwner = {}, duels = {} }, Elo)
	local seen = {}
	for _, seat in seats do
		local id, uid = seat.owner, seat.uid
		if uid and uid ~= 0 and not seen[uid] and id > 0 and not self.byOwner[id]
			and (sim.o_spawned[id] == 1 or (sim._pending_spawn and sim._pending_spawn[id] ~= nil))
			and sim.o_alive[id] == 1 and sim.o_bot[id] ~= 1
			and seat.rating ~= nil then
			local r = { uid = uid, owner = id, rating = seat.rating, party = seat.party, fought = {} }
			self.byOwner[id], seen[uid] = r, true
			table.insert(self.rows, r)
		end
	end
	-- Do not offer points to a lone player or a party without independent opponents.
	for _, r in self.rows do
		if r ~= self.rows[1] and (not r.party or r.party ~= self.rows[1].party) then
			return self
		end
	end
	return nil
end

-- Only successful actions in Sim count. Spawn, ping, untrusted result reports and
-- rejected orders are not evidence of play.
function Elo:action(owner, tick)
	local r = self.byOwner[owner]
	if not r or r.out or r.gone or r.active then return end
	r.first = r.first or tick
	if tick - r.first >= ORDER_GAP then r.active = tick end
end

-- Called only on actual land lost in combat, never on aim, launch or a menu click.
function Elo:contact(attacker, defender)
	local a, b = self.byOwner[attacker], self.byOwner[defender]
	if not a or not b or a == b or a.out or b.out or a.gone or b.gone or a.fought[b] then return end
	if a.party and a.party == b.party then return end
	a.fought[b], b.fought[a] = true, true
	table.insert(self.duels, { a, b })
end

function Elo:leave(owner, tick, disconnected)
	local r = self.byOwner[owner]
	if not r or r.out or r.gone then return end
	r.gone = tick
	if not disconnected then r.out = tick end
end

function Elo:reconnect(owner, uid, tick)
	local r = self.byOwner[owner]
	if r and r.uid == uid and r.gone and not r.out and tick - r.gone < RECONNECT then
		r.gone = nil
	end
end

-- Finish when the human competition is decided. No reason to wait for bots.
-- Freeze eligibility at the FIRST exit in each pair. Someone cannot qualify
-- retroactively by playing against AI after an opponent left.
function Elo:step(sim, over)
	if self.done then return nil end
	local live, missing = 0, 0
	for _, r in self.rows do
		if not r.out then
			if sim.o_alive[r.owner] ~= 1 or (r.gone and (over or sim.tick - r.gone >= RECONNECT)) then
				r.out = r.gone or sim.tick
			elseif r.gone then
				missing += 1
			else
				live += 1
			end
		end
	end
	if not over and (live > 1 or missing > 0) then return nil end
	self.done = true
	local pairsWon, counts = {}, {}
	for _, pair in self.duels do
		local a, b = pair[1], pair[2]
		local endTick = math.min(a.out or sim.tick, b.out or sim.tick)
		if endTick - self.start < MIN_TICKS or not a.active or not b.active
			or a.active > endTick or b.active > endTick then continue end
		local x, y = a.out or math.huge, b.out or math.huge
		if x == y then
			-- Same-tick knockouts, or two survivors when a third nation won: no transfer.
			if a.out or (sim.winner ~= a.owner and sim.winner ~= b.owner) then continue end
			if sim.winner == b.owner then a, b = b, a end
		elseif x < y then
			a, b = b, a
		end
		counts[a] = (counts[a] or 0) + 1
		counts[b] = (counts[b] or 0) + 1
		table.insert(pairsWon, { a, b })
	end
	local results = {}
	for _, pair in pairsWon do
		local winner, loser = pair[1], pair[2]
		local rivals = math.max(counts[winner], counts[loser])
		local k = if rivals == 1 then 16 elseif rivals == 2 then 24 else 32
		local expected = 1 / (1 + 10 ^ ((loser.rating - winner.rating) / 400))
		local points = k * (1 - expected) / rivals
		for _, r in pair do
			local other = if r == winner then loser else winner
			results[r.uid] = results[r.uid] or {}
			table.insert(results[r.uid], { uid = other.uid, points = if r == winner then points else -points })
		end
	end
	return results
end

return Elo
