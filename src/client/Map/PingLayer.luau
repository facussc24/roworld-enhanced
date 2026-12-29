--!native
-- Tactical Pings & Nation Emotes on the 2D map (DESIGN_PRINCIPLES.md).
--
-- Lives inside the `RofrontMapLabels` ScreenGui so animated radar rings and bobbing emote bubbles
-- NEVER trigger full-map ScreenGui relayouts on `RofrontMap` (~13k objects).
-- All GUI nodes are pooled and written only while active.
local RS = game:GetService("ReplicatedStorage")
local Airfront = RS:WaitForChild("Airfront")
local Defs = require(Airfront:WaitForChild("Core"):WaitForChild("Defs")) :: any
local Emotes = require(Airfront:WaitForChild("Data"):WaitForChild("Emotes")) :: any
local FrameClock = require(script.Parent:WaitForChild("FrameClock")) :: any

local PingLayer = {}
PingLayer.__index = PingLayer

PingLayer.Z = 28
PingLayer.PING_LIFE_S = 5.5
PingLayer.EMOTE_LIFE_S = 3.8
PingLayer.MAX_PINGS = 12
PingLayer.MAX_EMOTES = 16
PingLayer.FONT = Font.fromId(12187365977, Enum.FontWeight.Bold)
PingLayer.FONT_SUB = Font.fromId(12187365977, Enum.FontWeight.Medium)

type ActivePing = {
	u: number,
	v: number,
	t0: number,
	kind: string,
	label: string,
	glyph: string,
	sender: string,
	color: Color3,
}

type ActiveEmote = {
	owner: number,
	u: number,
	v: number,
	t0: number,
	glyph: string,
	accent: Color3,
}

type PingGui = {
	holder: Frame,
	ring1: Frame,
	ring1_stroke: UIStroke,
	ring2: Frame,
	ring2_stroke: UIStroke,
	badge: Frame,
	badge_stroke: UIStroke,
	glyph: TextLabel,
	pill: Frame,
	pill_stroke: UIStroke,
	title: TextLabel,
	sender: TextLabel,
	vis: boolean,
}

type EmoteGui = {
	bubble: Frame,
	stroke: UIStroke,
	tail: Frame,
	glyph: TextLabel,
	vis: boolean,
}

local function ease_out_back(t: number): number
	local c1 = 1.70158
	local c3 = c1 + 1
	local x = t - 1
	return 1 + c3 * x * x * x + c1 * x * x
end

local function make_circle(parent: Instance, name: string, z: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundTransparency = 1
	f.BorderSizePixel = 0
	f.ZIndex = z
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Parent = f
	f.Parent = parent
	return f, s
end

function PingLayer.new(parent: Instance, view: any)
	local self = setmetatable({}, PingLayer) :: any
	local root = Instance.new("Frame")
	root.Name = "Pings"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = PingLayer.Z
	root.Parent = parent
	self.root = root
	self.view = view
	self._state = nil :: any
	self._pings = {} :: { ActivePing }
	self._emotes = {} :: { ActiveEmote }
	self._ping_gui = {} :: { PingGui }
	self._emote_gui = {} :: { EmoteGui }
	return self
end

function PingLayer.bind(self: any, state: any)
	self._state = state
	table.clear(self._pings)
	table.clear(self._emotes)
end

function PingLayer.unbind(self: any)
	self._state = nil
	table.clear(self._pings)
	table.clear(self._emotes)
	for _, g in self._ping_gui do
		g.vis = false
		g.holder.Visible = false
	end
	for _, g in self._emote_gui do
		g.vis = false
		g.bubble.Visible = false
	end
end

function PingLayer.destroy(self: any)
	self:unbind()
	self.root:Destroy()
end

--- Display a tactical map ping ({ kind, tile, owner, name }).
function PingLayer.show_ping(self: any, data: { [string]: any })
	local st = self._state
	if st == nil or type(data) ~= "table" then
		return
	end
	local def = Emotes.ping(data.kind)
	if def == nil or type(data.tile) ~= "number" or data.tile < 0 then
		return
	end
	local W = st.map.W or Defs.W
	local tile = math.floor(data.tile)
	if #self._pings >= PingLayer.MAX_PINGS then
		table.remove(self._pings, 1)
	end
	table.insert(self._pings, {
		u = tile % W + 0.5,
		v = tile // W + 0.5,
		t0 = FrameClock.now(),
		kind = def.kind,
		label = Emotes.ping_label(def.kind),
		glyph = def.glyph,
		sender = tostring(data.name or ""),
		color = Emotes.color3(def.color),
	})
end

--- Display an animated emote speech bubble over `data.owner`'s nation ({ emote_id, owner, name }).
function PingLayer.show_emote(self: any, data: { [string]: any })
	local st = self._state
	if st == nil or type(data) ~= "table" then
		return
	end
	local def = Emotes.emote(data.emote_id)
	local owner = tonumber(data.owner) or 0
	if def == nil or owner <= 0 then
		return
	end
	local u, v = -1, -1
	local labels = self.view and self.view.layers and self.view.layers.labels
	if labels ~= nil and type(labels.name_location) == "function" then
		local ok, loc = pcall(labels.name_location, labels, owner)
		if ok and type(loc) == "table" then
			u, v = loc[1], loc[2]
		end
	end
	if u < 0 then
		local t = if type(st.label_tile) == "function" then st:label_tile(owner) else -1
		if t < 0 then
			local o = st:get_owner(owner)
			t = if o ~= nil and tonumber(o.spawn_tile) then (o.spawn_tile :: number) else -1
		end
		if t < 0 then
			return
		end
		local W = st.map.W or Defs.W
		u, v = t % W + 0.5, t // W + 0.5
	end
	-- Replace any existing emote for the same owner so rapid emotes stay clean
	for i = #self._emotes, 1, -1 do
		if self._emotes[i].owner == owner then
			table.remove(self._emotes, i)
		end
	end
	if #self._emotes >= PingLayer.MAX_EMOTES then
		table.remove(self._emotes, 1)
	end
	table.insert(self._emotes, {
		owner = owner,
		u = u,
		v = v,
		t0 = FrameClock.now(),
		glyph = def.glyph,
		accent = Emotes.color3(def.accent),
	})
end

local function acquire_ping_gui(self: any, idx: number): PingGui
	local g = self._ping_gui[idx]
	if g ~= nil then
		return g
	end
	local holder = Instance.new("Frame")
	holder.Name = "TacticalPing"
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(0, 0)
	holder.ZIndex = PingLayer.Z
	holder.Parent = self.root

	local ring1, r1s = make_circle(holder, "Ring1", PingLayer.Z)
	local ring2, r2s = make_circle(holder, "Ring2", PingLayer.Z)

	local badge = Instance.new("Frame")
	badge.Name = "Badge"
	badge.AnchorPoint = Vector2.new(0.5, 0.5)
	badge.BackgroundColor3 = Color3.new(1, 1, 1)
	badge.BorderSizePixel = 0
	badge.Size = UDim2.fromOffset(30, 30)
	badge.ZIndex = PingLayer.Z + 1
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0.5, 0)
	bc.Parent = badge
	local bs = Instance.new("UIStroke")
	bs.Thickness = 2.6
	bs.Parent = badge
	badge.Parent = holder

	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.FontFace = PingLayer.FONT
	glyph.TextSize = 16
	glyph.ZIndex = PingLayer.Z + 2
	glyph.Parent = badge

	local pill = Instance.new("Frame")
	pill.Name = "Pill"
	pill.AnchorPoint = Vector2.new(0.5, 0)
	pill.Position = UDim2.fromOffset(0, 20)
	pill.AutomaticSize = Enum.AutomaticSize.XY
	pill.Size = UDim2.fromOffset(0, 0)
	pill.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	pill.BackgroundTransparency = 0.1
	pill.BorderSizePixel = 0
	pill.ZIndex = PingLayer.Z + 2
	local pc = Instance.new("UICorner")
	pc.CornerRadius = UDim.new(0, 7)
	pc.Parent = pill
	local ps = Instance.new("UIStroke")
	ps.Thickness = 1.4
	ps.Parent = pill
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = pill
	local list = Instance.new("UIListLayout")
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.Padding = UDim.new(0, 1)
	list.Parent = pill
	pill.Parent = holder

	local title = Instance.new("TextLabel")
	title.Name = "Title"
	title.BackgroundTransparency = 1
	title.AutomaticSize = Enum.AutomaticSize.XY
	title.Size = UDim2.fromOffset(0, 0)
	title.FontFace = PingLayer.FONT
	title.TextSize = 12
	title.TextColor3 = Color3.fromRGB(248, 250, 252)
	title.ZIndex = PingLayer.Z + 3
	title.Parent = pill

	local sender = Instance.new("TextLabel")
	sender.Name = "Sender"
	sender.BackgroundTransparency = 1
	sender.AutomaticSize = Enum.AutomaticSize.XY
	sender.Size = UDim2.fromOffset(0, 0)
	sender.FontFace = PingLayer.FONT_SUB
	sender.TextSize = 10
	sender.TextColor3 = Color3.fromRGB(148, 163, 184)
	sender.ZIndex = PingLayer.Z + 3
	sender.Parent = pill

	g = {
		holder = holder,
		ring1 = ring1,
		ring1_stroke = r1s,
		ring2 = ring2,
		ring2_stroke = r2s,
		badge = badge,
		badge_stroke = bs,
		glyph = glyph,
		pill = pill,
		pill_stroke = ps,
		title = title,
		sender = sender,
		vis = true,
	}
	self._ping_gui[idx] = g
	return g
end

local function acquire_emote_gui(self: any, idx: number): EmoteGui
	local g = self._emote_gui[idx]
	if g ~= nil then
		return g
	end
	local bubble = Instance.new("Frame")
	bubble.Name = "NationEmote"
	bubble.AnchorPoint = Vector2.new(0.5, 1)
	bubble.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	bubble.BorderSizePixel = 0
	bubble.Size = UDim2.fromOffset(36, 36)
	bubble.ZIndex = PingLayer.Z + 2
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = bubble
	local s = Instance.new("UIStroke")
	s.Thickness = 2.2
	s.Color = Color3.fromRGB(30, 41, 59)
	s.Parent = bubble

	local tail = Instance.new("Frame")
	tail.Name = "Tail"
	tail.AnchorPoint = Vector2.new(0.5, 0.5)
	tail.Position = UDim2.new(0.5, 0, 1, 1)
	tail.Size = UDim2.fromOffset(8, 8)
	tail.Rotation = 45
	tail.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	tail.BorderSizePixel = 0
	tail.ZIndex = PingLayer.Z + 1
	tail.Parent = bubble

	local glyph = Instance.new("TextLabel")
	glyph.Name = "Glyph"
	glyph.BackgroundTransparency = 1
	glyph.Size = UDim2.fromScale(1, 1)
	glyph.FontFace = PingLayer.FONT
	glyph.TextSize = 18
	glyph.ZIndex = PingLayer.Z + 3
	glyph.Parent = bubble

	bubble.Parent = self.root
	g = { bubble = bubble, stroke = s, tail = tail, glyph = glyph, vis = true }
	self._emote_gui[idx] = g
	return g
end

function PingLayer.tick(self: any, _dt: number)
	local cam = self.view.rig
	local now = FrameClock.now()

	-- 1) Tactical Pings
	local pings = self._pings
	local keep_p = 0
	local used_p = 0
	for i = 1, #pings do
		local p = pings[i]
		local el = now - p.t0
		if el >= PingLayer.PING_LIFE_S then
			continue
		end
		keep_p += 1
		pings[keep_p] = p
		local x, y = cam:map_to_screen(p.u, p.v)
		if not cam:on_screen(x, y, 80) then
			continue
		end
		used_p += 1
		local g = acquire_ping_gui(self, used_p)
		if not g.vis then
			g.vis = true
			g.holder.Visible = true
		end
		local fade = if el > PingLayer.PING_LIFE_S - 0.8 then math.clamp((PingLayer.PING_LIFE_S - el) / 0.8, 0, 1) else 1
		local pop = ease_out_back(math.clamp(el / 0.28, 0, 1))
		local sz = math.round(30 * pop)
		g.holder.Position = UDim2.fromOffset(math.round(x), math.round(y))
		g.badge.Size = UDim2.fromOffset(sz, sz)
		g.badge.BackgroundTransparency = 1 - fade
		if g.col ~= p.color then
			g.col = p.color
			g.badge_stroke.Color = p.color
			g.glyph.TextColor3 = p.color
			g.ring1_stroke.Color = p.color
			g.ring2_stroke.Color = p.color
			g.pill_stroke.Color = p.color
		end
		g.badge_stroke.Transparency = 1 - fade
		if g.glyph_txt ~= p.glyph then
			g.glyph_txt = p.glyph
			g.glyph.Text = p.glyph
		end
		g.glyph.TextTransparency = 1 - fade

		-- Double concentric pulsing radar rings
		local r1p = (el * 0.85) % 1
		local r2p = (el * 0.85 + 0.5) % 1
		local d1 = math.round(28 + r1p * 74)
		local d2 = math.round(28 + r2p * 74)
		g.ring1.Size = UDim2.fromOffset(d1, d1)
		g.ring1_stroke.Transparency = math.clamp(1 - (1 - r1p) * 0.78 * fade, 0, 1)
		g.ring2.Size = UDim2.fromOffset(d2, d2)
		g.ring2_stroke.Transparency = math.clamp(1 - (1 - r2p) * 0.78 * fade, 0, 1)

		if g.title_txt ~= p.label then
			g.title_txt = p.label
			g.title.Text = p.label
		end
		g.title.TextTransparency = 1 - fade
		if g.sender_txt ~= p.sender then
			g.sender_txt = p.sender
			g.sender.Visible = p.sender ~= ""
			g.sender.Text = p.sender
		end
		g.sender.TextTransparency = 1 - fade
		g.pill.BackgroundTransparency = 1 - 0.9 * fade
		g.pill_stroke.Transparency = 1 - 0.7 * fade
	end
	for i = #pings, keep_p + 1, -1 do
		pings[i] = nil
	end
	for i = used_p + 1, #self._ping_gui do
		local g = self._ping_gui[i]
		if g.vis then
			g.vis = false
			g.holder.Visible = false
		end
	end

	-- 2) Nation Emotes
	local emotes = self._emotes
	local keep_e = 0
	local used_e = 0
	for i = 1, #emotes do
		local e = emotes[i]
		local el = now - e.t0
		if el >= PingLayer.EMOTE_LIFE_S then
			continue
		end
		keep_e += 1
		emotes[keep_e] = e
		local x, y = cam:map_to_screen(e.u, e.v)
		if not cam:on_screen(x, y, 64) then
			continue
		end
		used_e += 1
		local g = acquire_emote_gui(self, used_e)
		if not g.vis then
			g.vis = true
			g.bubble.Visible = true
		end
		local fade = if el > PingLayer.EMOTE_LIFE_S - 0.6 then math.clamp((PingLayer.EMOTE_LIFE_S - el) / 0.6, 0, 1) else 1
		local pop = ease_out_back(math.clamp(el / 0.28, 0, 1))
		local bob = math.sin(el * 4.2) * 3.5
		local sz = math.round(36 * pop)
		g.bubble.Position = UDim2.fromOffset(math.round(x), math.round(y - 22 + bob))
		g.bubble.Size = UDim2.fromOffset(sz, sz)
		g.bubble.BackgroundTransparency = 1 - fade
		g.tail.BackgroundTransparency = 1 - fade
		g.stroke.Color = e.accent
		g.stroke.Transparency = 1 - fade
		g.glyph.Text = e.glyph
		g.glyph.TextColor3 = e.accent
		g.glyph.TextTransparency = 1 - fade
	end
	for i = #emotes, keep_e + 1, -1 do
		emotes[i] = nil
	end
	for i = used_e + 1, #self._emote_gui do
		local g = self._emote_gui[i]
		if g.vis then
			g.vis = false
			g.bubble.Visible = false
		end
	end
end

return PingLayer
