--!nocheck
-- Real MatchServer, wire intents, Sim and Elo. Only transport, storage and player identities are fakes.
require("./prelude")
require("./fixtures/fixture_maps")
local Map = require("../src/shared/Core/WorldMap").get("onion")
local Sim = require("../src/shared/Core/Sim")
local MatchServer = require("../src/server/MatchServer")
local Session = require("../src/client/Session")
local Protocol = require("../src/shared/Net/Protocol")
local Store = require("../src/server/EloStore")
local GameModes = require("../src/shared/Data/GameModes")
local OP = Protocol.OP
local function identity(v) return v end
Protocol.set_codec({ compress = identity, decompress = identity })
local db = {}
function db:GetAsync(k) return self[k] end
function db:UpdateAsync(k, f) self[k] = f(self[k]) return self[k] end
local service = { calls = 0 }
function service:is_player(peer) return peer.UserId ~= nil end
function service:profile(peer) return Store.read(db, peer.UserId) end
function service:settle(results)
	self.calls += 1
	for uid, duels in results do Store.save(db, uid, "m1", 1000, duels) end
end
local a, b, observer = { UserId = 42 }, { UserId = 84 }, { UserId = 88 }
local function match(kind, second)
	local server = MatchServer.new({
		elo = service,
		seed = function() return 32 end, now_ms = function() return 100 end,
		send = function() end, peers = function() return {} end,
		lobby = {
			countdown = function() return 0 end,
			info = function() return { map_id = "onion", mode = kind, game_mode = GameModes.of_lobby("id", kind), max = 3 } end,
			on_start = function(humans) return 3 - humans end,
			bot_names = function() return { "Player1", "Player2" } end,
		},
		make_sim = function(cfg)
			cfg.tribes, cfg.nations, cfg.spawn_ticks = 0, false, 10
			return Sim.new(Map, cfg)
		end,
	})
	local function join(p)
		server:join(p, { uid = tostring(p.UserId), name = "Commander", spectate = p == observer })
	end
	join(a)
	if second then join(b) end
	join(observer)
	server:_start_match()
	while server._start_job do server:_continue_start() end
	local sim = assert(server:sim())
	for _ = 1, 11 do server:_step_once() end
	assert(server:stage() == "playing")
	return server, sim
end
local _, practice = match("world", false)
assert(not practice._ranked)
local _, casual = match("ffa", true)
assert(not casual._ranked)
local server, s = match("world", true)
assert(s._ranked and #s._ranked.rows == 2 and #s.humans == 3)
local x, y = server:participant(a).owner, server:participant(b).owner
local board = {}
Session._on_net(board, OP.COSMETICS, {}, server:_competitive_roster())
assert(board.competitive_players[x] and board.competitive_players[y] and not board.competitive_players[s.humans[3]])
Session._on_net(board, OP.COSMETICS, {})
assert(not board.competitive_players)
assert(not s._ranked.byOwner[s.humans[3]] and server:participant(observer).owner == 0)
server:on_client(a, {}, OP.ELO, { rating = 9999 })
assert(s._ranked.byOwner[x].rating == 1000 and service.calls == 0)
print("ok · real spawn, spectator, bot fill, no rating in Classic or alone, client cannot set Elo")

-- A small controlled frontier independent of where automatic spawns landed.
local p
for t = 0, s.N - 6 do
	local free = true
	for j = 0, 5 do
		if not s:claimable(t+j) or buffer.readi32(s.owner, 4*(t+j)) ~= 0 then free = false break end
	end
	if free and t % s.W < s.W - 6 then p = t break end
end
assert(p)
s:set_owner(p + 2, x)
s:set_owner(p + 3, y)
s.o_shield_until[x], s.o_shield_until[y] = 0, 0
s.o_troops[x], s.o_troops[y] = 500000, 20000
local function order(peer, tile)
	assert(server:intent(peer, Protocol.encode_intent({ type = "attack", tile = tile, ratio = 0.1 })))
end
order(a, p+2)
server:_step_once()
assert(not s._ranked.byOwner[x].first, "an invalid order does not count")
order(a, p+1)
order(b, p+4)
server:_step_once()
assert(s._ranked.byOwner[x].first and s._ranked.byOwner[y].first)
-- Jump the simulation clock to skip a minute of uncontested play.
s.tick += 610
s.o_troops[x], s.o_troops[y] = 500000, 20000
order(b, p+2)
server:_step_once()
order(a, p+3)
for _ = 1, 40 do
	server:_step_once()
	if #s._ranked.duels > 0 then break end
end
assert(#s._ranked.duels == 1 and s._ranked.byOwner[x].active and s._ranked.byOwner[y].active)
assert(service.calls == 0)
server:leave(b)
assert(#server:_competitive_roster() == 1)
server:leave(a)
assert(service.calls == 1 and Store.read(db, 42).rating == 1008 and Store.read(db, 84).rating == 992)
assert(not db.u88)
local client = {}
Session._on_net(client, OP.ELO, Store.read(db, 42))
assert(client.elo.rating == 1008 and client.elo.last == 8)
print("ok · real PvP territory transfer, voluntary leave settles once, +8 / -8, client receives Elo")
