--!nocheck
-- Menu interactions under Lune. Fake the drawing primitives, keep the real callbacks, data and layout.
local r = require("./prelude")
local fs, luau = require("@lune/fs"), require("@lune/luau")
local Signal = require("../src/shared/Core/Signal")
local ctx = { vp = Vector2.new(812, 375), session = { inventory = { loaded = true, stars = 31, stars_earned = 3000 } } }
function ctx:sfx() end
function ctx:mp_waiting() return false end
local function frame()
	return { Scale = {}, Destroy = function() end, Activated = Signal.new(), MouseEnter = Signal.new(), MouseLeave = Signal.new() }
end
local function noop() end
local modules = { ["./UIMaps"] = { get = noop, paint = noop } }
local W = { Control = { _init = function(self) self.gui = frame() end, set_min_size = noop, set_mouse_filter = noop } }
function W.class(base)
	local c = setmetatable({}, { __index = base })
	c.__mt = { __index = c }
	return c
end
function W.Control.new() return setmetatable({}, { __index = W.Control }) end
local nodes = {}
local UICtx = { canvas = frame, commas = tostring, msec = function() return 0 end }
function UICtx.make(kind, props, parent)
	local n = frame()
	for k, v in props do n[k] = v end
	if n.Name then nodes[n.Name] = n end
	return n
end
function UICtx.data(name) return require("../src/shared/Data/" .. name) end
modules["./UICtx"] = UICtx
modules["./Widgets"] = W
modules["./UITheme"] = { core = function() return Signal end, scale = 1, text_width = function(s, size) return #s * size end }
modules["./Paint"] = {
	fit = noop, corner = noop, icon = frame, box = frame,
	text = function(_, s, x, y, w, h, size) return { Text = s, TextSize = size } end,
}
local function loadUI(name)
	local fn = luau.load(fs.readFile("src/client/UI/" .. name .. ".luau"), {
		debugName = name,
		environment = {
			require = function(m) return modules[m] or {} end,
			Random = { new = function() return { NextNumber = function() return 1 end } end },
			game = { GetService = noop }, Enum = r.Enum,
			Vector2 = r.Vector2, UDim2 = r.UDim2, Color3 = r.Color3,
		},
	})
	local mod = fn()
	modules["./" .. name] = mod
	return mod
end
local Cards = loadUI("ModeCards")
local Title = loadUI("TitleScreen")
local Rank = loadUI("RankCard")
local Board = loadUI("Leaderboard")
ctx.session.mode, ctx.session.MODE_MULTI = 2, 2
ctx.session.competitive_players = { [1] = true, [4] = true }
assert(Board.is_real_player(ctx, { id = 4 }) and not Board.is_real_player(ctx, { id = 3 }))
ctx.session.mode = 1
assert(not Board.is_real_player(ctx, { id = 4 }))
local Shortcut = loadUI("TitleShortcut")
local joined, cancelled, solo = {}, 0, 0
local t = setmetatable({
	ctx = ctx, _public = { state = "idle" }, join_public = Signal.new(),
	leave_line = Signal.new(), play_solo = Signal.new(), difficulty = 1,
}, Title.__mt)
t.join_public:Connect(function(m) table.insert(joined, m) end)
t.leave_line:Connect(function() cancelled += 1 end)
t.play_solo:Connect(function(d) assert(d == 1) solo += 1 end)
local menu = Cards.new(ctx, function(id) t:_play_mode(id) end)
local function widget()
	return {
		set_visible = function(w, v) w.visible = v end,
		set_disabled = function(w, v) w.disabled = v end,
		set_text = function(w, v) w.text = v end,
	}
end
local function card()
	return { btn = widget(), icon = widget(), thumb_node = widget(), title = widget(), status = widget(), pill = widget(), pill_l = widget() }
end
modules["./UITheme"].fmt_time = tostring
modules["./UITheme"].set_swatch_color = noop
t._modes, t._mp_row, t._dock_div = menu, widget(), widget()
t._cards = { card(), card() }
t._kinds = { "ffa", "world", "team" }
t._lobbies_msec = 0
t._lobbies = {
	{ mode = "world", starts_in = 15, map = "world", max = 50, players = 2 },
	{ starts_in = 35, map = "europe", max = 30, players = 4 },
	{ mode = "team", starts_in = 40, teams = 2, max = 30, players = 6 },
}
ctx.compact = true
menu:layout(440, true)
t:_refresh_mp()
assert(#menu.cards == 3 and not t._mp_row.visible)
ctx.session.elo = { rating = 1008, games = 1, last = 8 }
t:_refresh_mp()
assert(menu._eloLine.Text == "1008 Elo")
nodes.Mode_classic.Activated:Fire()
nodes.Mode_multiplayer.Activated:Fire()
assert(t._mp_row.visible and t._cards[1].mode == "ffa" and t._cards[2].mode == "team")
assert(t._cards[1].lobby.map == "europe" and t._cards[1].status.text:find("4/30"))
assert(#joined == 0 and solo == 1)
for _, mode in { "ffa", "team" } do
	t:_quick_play(mode)
	t:_quick_play(mode)
	assert(joined[#joined] == mode and t._public.state == "joining")
	t:set_public({ state = "line", mode = mode })
	assert(menu._tags.multiplayer.Text == "CANCEL" and menu._tags.competitive.Text == "WAIT")
	nodes.Mode_multiplayer.Activated:Fire()
	t:set_public({state = "idle"})
end
assert(cancelled == 2 and #joined == 2)
nodes.Mode_competitive.Activated:Fire()
assert(t._cards[1].mode == "world" and not t._cards[2].btn.visible)
assert(t._cards[1].lobby.map == "world" and t._cards[1].status.text:find("2/50"))
t:_quick_play(t._cards[1].mode)
assert(joined[3] == "world")
t:set_public({ state = "line", mode = "world" })
menu:layout(900, false)
assert(menu._eloLine.Text == "Silver · 1008 Elo")
assert(menu._tags.competitive.Text == "CANCEL")
nodes.Mode_competitive.Activated:Fire()
assert(cancelled == 3)
t:join_failed()
t:set_public({state = "idle"})
t:show_multiplayer()
assert(t._cards[1].mode == "ffa" and t._cards[2].mode == "team" and #joined == 3)
t._in_party, t._party_leader = true, false
t:_quick_play("world")
assert(#joined == 3)
menu:set_busy(true)
nodes.Mode_classic.Activated:Fire()
assert(solo == 1)
local rank = Rank.new(ctx)
rank:refresh(550, 65, true)
nodes.Ranks.Activated:Fire()
assert(rank._panel and rank._panel == nodes.RankList)
nodes.RankList.Activated:Fire()
assert(not rank._panel)
for _, kind in { "arsenal", "skins" } do
	local shortcut = Shortcut.new(ctx, kind)
	shortcut:set_scale(Shortcut.PHONE_K)
	local opened = false
	shortcut.pressed:Connect(function() opened = true end)
	nodes.Open.Activated:Fire()
	assert(opened)
end
print("Menu: both layouts, solo, queue, double click, cancel, party, ranks, shortcuts passed")
