--!nocheck
require("./prelude")
local Elo = require("../src/server/CompetitiveElo")
local Store = require("../src/server/EloStore")
local Ranks = require("../src/shared/Data/CompetitiveRanks")
local function game(n)
	local s = { tick = 200, game_mode = "competitive", o_alive = {}, o_spawned = {}, o_bot = {} }
	local seats = {}
	for i = 1, n do
		s.o_alive[i], s.o_spawned[i], s.o_bot[i] = 1, 1, 0
		seats[i] = { uid = 100 + i, owner = i, rating = 1000 }
	end
	return s, seats
end
local function active(s, seats)
	local r = assert(Elo.new(s, seats))
	for _, v in seats do
		r:action(v.owner, 205)
		r:action(v.owner, 320)
	end
	s.tick = 805
	return r
end

do
	local s, seats = game(50)
	for i = 2, 50 do s.o_bot[i] = 1 end
	assert(not Elo.new(s, seats), "49 fake human slots")
	s.o_bot[2] = 0
	seats[2].uid = seats[1].uid
	assert(not Elo.new(s, seats), "duplicate account")
	seats[2].uid = 102
	seats[2].rating = nil
	assert(not Elo.new(s, seats), "unreadable profile")
	seats[2].rating = 1000
	seats[1].party, seats[2].party = "party", "party"
	assert(not Elo.new(s, seats), "party alone")
	seats[2].party = nil
	s.game_mode = "classic"
	assert(not Elo.new(s, seats))
	s.game_mode = "competitive"
	local r = active(s, seats)
	assert(#r.rows == 2)
	r:contact(1, 3)
	r:contact(4, 2)
	s.winner = 1
	assert(next(r:step(s, true)) == nil, "winning against bots alone never pays")
end
print("ok · practice, duplicate accounts, bots, party, missing ratings and Classic excluded")

for _, kind in { "early", "inactive", "same-tick", "third-party", "normal", "upset", "quit", "disconnect", "rejoin" } do
	local s, seats = game(2)
	if kind == "upset" then seats[2].rating = 1400 end
	local r = active(s, seats)
	r:contact(1, 2)
	r:contact(2, 1)
	assert(#r.duels == 1 and r:step(s, false) == nil)
	if kind == "early" then s.tick = 799 end
	if kind == "inactive" then r.rows[2].active = nil end
	if kind == "same-tick" then s.o_alive[1] = 0 end
	if kind == "quit" then
		r:leave(2, 800, false)
		r:reconnect(2, 102, 801)
	elseif kind == "disconnect" or kind == "rejoin" then
		r:leave(2, 805, true)
		s.tick = 1104
		assert(not r:step(s, false))
		if kind == "rejoin" then
			r:reconnect(2, 102, 1104)
			s.o_alive[2] = 0
		else
			r:reconnect(2, 333, 1104)
		end
		s.tick = 1105
	elseif kind ~= "third-party" then
		s.o_alive[2] = 0
	end
	local results = assert(r:step(s, kind == "third-party"))
	assert(not r:step(s, true), "settles once")
	if kind == "early" or kind == "inactive" or kind == "same-tick" or kind == "third-party" then
		assert(next(results) == nil, kind)
	else
		local d = results[101][1].points
		assert(results[102][1].points == -d and (if kind == "upset" then d > 14 else d == 8), kind)
	end
end
print("ok · minute gate, AFK, ties, upsets, explicit exit, disconnect grace and reconnect")

for _, n in { 3, 4, 50 } do
	local s, seats = game(n)
	local r = active(s, seats)
	for i = 1, n do
		for j = i+1, n do r:contact(i, j) end
	end
	for i = n, 2, -1 do
		s.tick += 1
		s.o_alive[i] = 0
		local result = r:step(s, false)
		if i > 2 then assert(not result) continue end
		local balance = 0
		for uid, duels in result do
			local delta = 0
			for _, v in duels do delta += v.points end
			balance += delta
			if uid == 101 then assert(math.round(delta) == (if n == 3 then 12 else 16)) end
		end
		assert(math.abs(balance) < 1e-6)
	end
end
do
	local s, seats = game(3)
	seats[1].party, seats[2].party = "group", "group"
	local r = active(s, seats)
	r:contact(1, 2)
	r:contact(1, 3)
	s.winner = 1
	local result = r:step(s, true)
	assert(not result[102] and result[101][1].uid == 103)
end
print("ok · 3/4/50 human placements, score bounds, same-party filter, winner among survivors")

local db = { rows = {} }
function db:GetAsync(k) return self.rows[k] end
function db:UpdateAsync(k, f)
	local value = f(self.rows[k])
	local retry = f(self.rows[k])
	assert(retry.rating == value.rating)
	self.rows[k] = value
	if self.lostReply then self.lostReply = false error("response lost") end
	return value
end
assert(Ranks.name(Store.read(db, 101)) == "Unranked")
local vs = { { uid = 102, points = 8 } }
db.lostReply = true
assert(not pcall(Store.save, db, 101, "one", 5, vs))
local first = Store.save(db, 101, "one", 5, vs)
assert(first.games == 1 and first.rating == 1008 and first.last == 8)
assert(Store.save(db, 101, "two", 6, vs).last == 4)
assert(Store.save(db, 101, "three", 7, vs).last == 2)
local capped, hit = Store.save(db, 101, "four", 8, vs)
assert(hit and capped.games == 3 and capped.rating == 1014)
assert(Store.save(db, 101, "five", 9, { { uid = 103, points = -8 } }).rating == 1006)
assert(Store.save(db, 101, "six", 86410, vs).rating == 1014)
assert(not Store.read(db, 101).recent and not Store.read(db, 101).receipts)
assert(Ranks.name(Store.read(db, 101)) == "Silver")
db.rows.u888 = {}
assert(not pcall(Store.read, db, 888))
print("ok · storage replay, lost reply, rematch weights, daily expiry, new rivals and private history")
