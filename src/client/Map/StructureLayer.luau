--!native
-- Structure icons on the 2D map:
--   * a plate per structure in its kind's shape (Assets/MapSprites: City squircle, Port disc, Factory
--     cog, Defense Post shield, SAM Launcher dome, Missile Silo bullet, Artillery diamond, Airfield
--     runway, Railgun hexagon), fill = the owner's territory colour at HSV value x0.65, rim = the
--     border colour (the territory colour for the local player) at value x0.1, a white glyph inside;
--     under construction: grey fill 198 / rim 127;
--   * size: ICON_SIZE * iconScale px, iconScale = DOT_SCALE (0.3, no glyph)
--     when zoom <= DOTS_ZOOM, zoom / GROW_ZOOM above GROW_ZOOM, else
--     min(1, zoom / SCALE_FACTOR_OUT); per-kind shape scale; zoom = the camera zoom
--     (device px per full-size tile; a tile is k_lin full-size tiles, a GUI px DEVICE_RATIO
--     device px);
--   * level >= 2: the level number above the plate (0.4 plate sizes up);
--   * a progress bar, 14 x 3 full-size tiles centred 6 tiles below the structure
--     (1-tile black border; fill red < 25 % < orange < 50 % < yellow < 75 % < green): construction
--     progress, and a SAM's / silo's missile readiness while missiles reload (Ev.STRUCT_SHOTS).
-- Roblox: pooled plates, positions rewritten only when the camera or the structure set changed. A
-- plate is one ImageLabel with the glyph inside it: the shape's rim and fill in one image
-- (Sprites.shapes_one, tinted with the fill colour: its rim pixels are the grey that makes the rim's
-- tenth of the value). It was a Frame holding a rim image, a fill image, the glyph and a level
-- label, five objects for each of a late game's 500 structures, all laid out again on every camera
-- move (2026-10-08, docs/performance.md). The level label is made when a structure has a level to
-- show. While shapes_one has not loaded, every plate keeps a second image for the fill.
-- (2026-10-26, phones' slow frames: a plate and its bar remember what they were last given and are
-- written only what changed, read nothing back from Roblox; a structure's own event redraws that
-- structure alone, where every SAM shot on the map used to redraw every plate.)
local RS = game:GetService("ReplicatedStorage")
local Airfront = RS:WaitForChild("Airfront")
local Defs = require(Airfront:WaitForChild("Core"):WaitForChild("Defs")) :: any
local Rules = require(Airfront:WaitForChild("Core"):WaitForChild("Rules")) :: any
local Sprites = require(Airfront:WaitForChild("Assets"):WaitForChild("MapSprites")) :: any
local FrameClock = require(script.Parent:WaitForChild("FrameClock")) :: any
--- Sprites.shapes_one is used once it is known to have loaded (an image still in moderation would leave
--- every plate invisible).
local ONE: any = Sprites.shapes_one
local one_ready = false
if ONE ~= nil then
	(require(script.Parent:WaitForChild("AtlasReady")) :: any).watch(ONE.id, function()
		one_ready = true
	end)
end

local Hit = require(script.Parent:WaitForChild("StructureHit"))
local StructureLayer = {}
StructureLayer.__index = StructureLayer

-- icon sizes and zooms
StructureLayer.ICON_SIZE = 30 -- 60 device px at device pixel ratio 2
StructureLayer.DEVICE_RATIO = 2.0
StructureLayer.DOTS_ZOOM = 1.2
StructureLayer.DOT_SCALE = 0.3
StructureLayer.SCALE_FACTOR_OUT = 3.0
StructureLayer.GROW_ZOOM = 7.0
--- per structure kind (Defs.S_*, 0-based) — index with kind + 1: the plate's size (x ICON_SIZE) and
--- the share of it the glyph spans (ICON_FILL / SHAPE_SCALE of the plate), set with the art
StructureLayer.SHAPE_SCALE = table.clone(Sprites.shape_scale)
StructureLayer.ICON_FILL = table.clone(Sprites.icon_fill)
StructureLayer.FILL_V = 0.65
StructureLayer.BORDER_V = 0.1
StructureLayer.BORDER_DARKEN = 0.125
StructureLayer.CONSTRUCT_FILL = Color3.fromRGB(198, 198, 198)
StructureLayer.CONSTRUCT_BORDER = Color3.fromRGB(127, 127, 127)
StructureLayer.Z = 10
-- progress bar (full-size tiles)
StructureLayer.BAR_W = 14
StructureLayer.BAR_H = 3
StructureLayer.BAR_OFFSET_Y = 6
StructureLayer.BAR_BORDER = 1
StructureLayer.BAR_THRESHOLDS = { 0.25, 0.5, 0.75 }
StructureLayer.BAR_COLORS = {
	Color3.new(0.91, 0.098, 0.098),
	Color3.new(0.941, 0.478, 0.098),
	Color3.new(0.792, 0.906, 0.059),
	Color3.new(0.173, 0.937, 0.071),
}
--- Bars narrower than this (px) are not drawn (far zoomed out).
StructureLayer.BAR_MIN_PX = 10
--- Zoom threshold (device px per full-size tile) above which subtle structure micro-life activates
--- (DESIGN_PRINCIPLES.md: zoomed out stays 100% classic clean; zoomed in adds SAM radar, Factory
--- pixel smoke, Silo ready LED, and completion/level-up rings on moving_overlay).
StructureLayer.MICRO_ZOOM = 5.0
StructureLayer.MICRO_MAX = 48
StructureLayer.PULSE_S = 0.75
local SHAPE_SCALE = StructureLayer.SHAPE_SCALE
local ICON_FILL = StructureLayer.ICON_FILL

type Plate = {
	--- the plate: the whole shape (rim and fill in one image, or the rim alone under `fill`)
	frame: ImageLabel,
	--- the inset shape over a two-image plate (made when one is needed)
	fill: ImageLabel?,
	glyph: ImageLabel,
	--- the level number (made when a structure has one)
	level: TextLabel?,
	x: number,
	y: number,
	bar: Frame?,
	bar_fill: Frame?,
	kind: number,
	owner: number,
	state_key: number,
	size: number,
	--- what the glyph and the bar were last given (Roblox's own values, kept here: a plate taken
	--- from the pool still shows them, so nothing needs resetting)
	glyph_on: boolean,
	bar_on: boolean,
	bar_w: number,
	bar_h: number,
	bar_x: number,
	bar_y: number,
	bar_edge: number,
	fill_w: number,
	fill_h: number,
	fill_c: number,
	--- the full pass that last saw it on screen
	pass: number,
}

local function value_scale(c: Color3, k: number): Color3
	local h, s, v = c:ToHSV()
	return Color3.fromHSV(h, s, v * k)
end

--- The owner's border colour (HSL lightness - 0.125, like MapSurface).
local function border_color(c: Color3): Color3
	local r, g, b = c.R, c.G, c.B
	local mx, mn = math.max(r, g, b), math.min(r, g, b)
	local l = (mx + mn) / 2
	local s, h = 0.0, 0.0
	if mx ~= mn then
		local d = mx - mn
		s = if l > 0.5 then d / (2 - mx - mn) else d / (mx + mn)
		if mx == r then
			h = (g - b) / d + (if g < b then 6 else 0)
		elseif mx == g then
			h = (b - r) / d + 2
		else
			h = (r - g) / d + 4
		end
		h /= 6
	end
	l = math.max(0, l - StructureLayer.BORDER_DARKEN)
	if s == 0 then
		return Color3.new(l, l, l)
	end
	local q = if l < 0.5 then l * (1 + s) else l + s - l * s
	local p = 2 * l - q
	local function hue(t: number): number
		if t < 0 then
			t += 1
		elseif t > 1 then
			t -= 1
		end
		if t < 1 / 6 then
			return p + (q - p) * 6 * t
		elseif t < 1 / 2 then
			return q
		elseif t < 2 / 3 then
			return p + (q - p) * (2 / 3 - t) * 6
		end
		return p
	end
	return Color3.new(hue(h + 1 / 3), hue(h), hue(h - 1 / 3))
end

function StructureLayer.new(parent: Instance, view: any)
	local self = setmetatable({}, StructureLayer) :: any
	local root = Instance.new("Frame")
	root.Name = "Structures"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = StructureLayer.Z
	root.Parent = parent
	self.root = root
	self.view = view
	self._state = nil :: any
	self._plates = {} :: { [number]: Plate }
	self._pool = {} :: { Plate }
	self._one_seen = false
	-- The progress bars change every frame while something is built or reloads, and late games
	-- always have some: they live in the map's moving ScreenGui (MapView.moving_overlay), so the
	-- plates' own, some 2,500 objects by then, is left alone between camera moves.
	local bars = Instance.new("Frame")
	bars.Name = "StructureBars"
	bars.BackgroundTransparency = 1
	bars.Size = UDim2.fromScale(1, 1)
	bars.ZIndex = StructureLayer.Z
	bars.Parent = if view ~= nil and view.moving_overlay ~= nil then view.moving_overlay else root
	self._bar_root = bars
	self._dirty = true
	self._cam_version = -1
	self._pass = 0
	--- sids of on-screen plates being built or reloading (updated every frame between full passes)
	self._anim = {} :: { [number]: boolean }
	--- sids a structure event named since the last frame (drawn again on their own)
	self._touched = {} :: { [number]: boolean }
	--- Micro-life state (pooled GUI nodes in `_bar_root` / `moving_overlay`, strictly zoom-gated)
	self._was_building = {} :: { [number]: boolean }
	self._seen_level = {} :: { [number]: number }
	self._pulses = {} :: { [number]: { kind: string, t0: number } }
	self._micro_radar = {} :: { { ring: Frame, stroke: UIStroke, arm: Frame, vis: boolean } }
	self._micro_smoke = {} :: { { p1: Frame, p2: Frame, vis: boolean } }
	self._micro_led = {} :: { { dot: Frame, halo: Frame, stroke: UIStroke, vis: boolean } }
	self._micro_pulse = {} :: { { ring: Frame, stroke: UIStroke, vis: boolean } }
	self._micro_was_on = false
	return self
end

function StructureLayer.bind(self: any, state: any)
	self:unbind()
	self._state = state
	self._dirty = true
end

function StructureLayer.unbind(self: any)
	self._state = nil
	for sid, p in self._plates do
		self:_release(p)
		self._plates[sid] = nil
	end
	table.clear(self._anim)
	table.clear(self._touched)
	table.clear(self._was_building)
	table.clear(self._seen_level)
	table.clear(self._pulses)
	self:_hide_micro()
end

function StructureLayer._hide_micro(self: any)
	if not self._micro_was_on then
		return
	end
	self._micro_was_on = false
	for _, g in self._micro_radar do
		if g.vis then
			g.vis = false
			g.ring.Visible = false
			g.arm.Visible = false
		end
	end
	for _, g in self._micro_smoke do
		if g.vis then
			g.vis = false
			g.p1.Visible = false
			g.p2.Visible = false
		end
	end
	for _, g in self._micro_led do
		if g.vis then
			g.vis = false
			g.dot.Visible = false
			g.halo.Visible = false
		end
	end
	for _, g in self._micro_pulse do
		if g.vis then
			g.vis = false
			g.ring.Visible = false
		end
	end
end

function StructureLayer.destroy(self: any)
	self:unbind()
	self._bar_root:Destroy()
	self.root:Destroy()
end

-- WorldView forwards GameState structure signals by these names (sid first). Only that structure is
-- drawn again: structure_leveled also comes with every SAM / silo shot (Ev.STRUCT_SHOTS, for its
-- reload bar), and in a late game's missile exchange that redrew all 500 plates a frame.
function StructureLayer.on_structure_added(self: any, sid: number?)
	if type(sid) == "number" then
		self._touched[sid] = true
	else
		self._dirty = true
	end
end
StructureLayer.on_structure_changed = StructureLayer.on_structure_added
function StructureLayer.on_structure_removed(self: any, sid: number?)
	if type(sid) == "number" then
		self._touched[sid] = true
		self._was_building[sid] = nil
		self._seen_level[sid] = nil
		self._pulses[sid] = nil
	else
		self._dirty = true
	end
end
function StructureLayer.on_structure_leveled(self: any, sid: number?)
	if type(sid) == "number" then
		self._touched[sid] = true
		local st = self._state
		local s = if st ~= nil then st.structures[sid] else nil
		if s ~= nil then
			local lv = s.level or 1
			local prev = self._seen_level[sid]
			if prev ~= nil and lv > prev and self._micro_was_on then
				self._pulses[sid] = { kind = "levelup", t0 = FrameClock.now() }
			end
			self._seen_level[sid] = lv
		end
	else
		self._dirty = true
	end
end

function StructureLayer.mark_structures_dirty(self: any)
	self._dirty = true
end

local function image(parent: Instance, name: string, id: string, z: number): ImageLabel
	local l = Instance.new("ImageLabel")
	l.Name = name
	l.BackgroundTransparency = 1
	l.Image = id
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.5)
	l.ZIndex = z
	l.Parent = parent
	return l
end

function StructureLayer._acquire(self: any): Plate
	local p = table.remove(self._pool)
	if p then
		p.frame.Visible = true
		return p
	end
	local f = Instance.new("ImageLabel")
	f.Name = "Structure"
	f.BackgroundTransparency = 1
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.ZIndex = StructureLayer.Z
	local glyph = image(f, "Glyph", Sprites.icons.id, StructureLayer.Z + 2)
	f.Parent = self.root
	return {
		frame = f,
		fill = nil,
		glyph = glyph,
		level = nil,
		kind = -1,
		owner = -1,
		state_key = -1,
		size = -1,
		x = -1e9,
		y = -1e9,
		glyph_on = true,
		bar_on = false,
		bar_w = -1,
		bar_h = -1,
		bar_x = -1e9,
		bar_y = -1e9,
		bar_edge = -1,
		fill_w = -1,
		fill_h = -1,
		fill_c = -1,
		pass = -1,
	}
end

--- The level label of a plate, made on first use.
local function level_label(p: Plate): TextLabel
	local level = p.level
	if level == nil then
		local l = Instance.new("TextLabel")
		l.Name = "Level"
		l.BackgroundTransparency = 1
		l.AnchorPoint = Vector2.new(0.5, 1)
		l.Position = UDim2.fromScale(0.5, 0.1)
		l.Size = UDim2.fromScale(1, 0.6)
		l.FontFace = Font.fromId(12187365977, Enum.FontWeight.Bold)
		l.TextScaled = true
		l.TextColor3 = Color3.new(1, 1, 1)
		l.ZIndex = StructureLayer.Z + 3
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.new(0, 0, 0)
		stroke.Thickness = 1.5
		stroke.Parent = l
		l.Parent = p.frame
		p.level = l
		level = l
	end
	return level :: TextLabel
end

function StructureLayer._release(self: any, p: Plate)
	p.frame.Visible = false
	if p.bar ~= nil and p.bar_on then
		p.bar.Visible = false
		p.bar_on = false
	end
	p.kind = -1
	p.owner = -1
	p.x, p.y = -1e9, -1e9
	p.state_key = -1
	table.insert(self._pool, p)
end

function StructureLayer._style(self: any, p: Plate, s: any, building: boolean)
	local st = self._state
	local k = s.kind
	-- one image for the plate once it has loaded (see the header)
	local one = one_ready
	-- (a number, not a string: built for every plate on screen at every camera move, and a phone pays
	-- for the strings it made; 2026-10-12)
	local key = (((k * 1024 + s.owner) * 2 + (if building then 1 else 0)) * 4096 + math.min(s.level or 1, 4095)) * 2
		+ (if one then 1 else 0)
	-- CAMBIO PROPIO: una super (Data/Specials) se ve mas grande, con el dibujo dorado y una estrella
	local super = st.special_sid ~= nil and st.special_sid[s.sid] == true
	key = key * 2 + (if super then 1 else 0)
	if key == p.state_key then
		return
	end
	p.state_key = key
	local shapes, icons, col = Sprites.shapes, Sprites.icons, k
	local fill_col, rim_col
	if building then
		fill_col, rim_col = StructureLayer.CONSTRUCT_FILL, StructureLayer.CONSTRUCT_BORDER
	else
		local c = st:owner_color(s.owner)
		fill_col = value_scale(c, StructureLayer.FILL_V)
		local b = if s.owner == st.local_owner then c else border_color(c)
		rim_col = value_scale(b, StructureLayer.BORDER_V)
	end
	local plate = p.frame
	local cell = shapes.cell
	plate.ImageRectSize = Vector2.new(cell, cell)
	plate.ImageRectOffset = Vector2.new(col * cell, 0)
	if one then
		plate.Image = ONE.id
		plate.ImageColor3 = fill_col
		if p.fill ~= nil then
			p.fill.Visible = false
		end
	else
		plate.Image = shapes.id
		plate.ImageColor3 = rim_col
		local fill = p.fill
		if fill == nil then
			local f = image(plate, "Fill", shapes.id, StructureLayer.Z + 1)
			f.Size = UDim2.fromScale(1, 1)
			p.fill = f
			fill = f
		end
		local f = fill :: ImageLabel
		f.Visible = true
		f.Image = shapes.id
		f.ImageRectOffset = Vector2.new(col * cell, cell)
		f.ImageRectSize = Vector2.new(cell, cell)
		f.ImageColor3 = fill_col
	end
	p.glyph.Image = icons.id
	p.glyph.ImageColor3 = if super then Color3.fromRGB(255, 209, 102) else Color3.new(1, 1, 1)
	local big = plate:FindFirstChild("Super") :: UIScale?
	if super and big == nil then
		local k2 = Instance.new("UIScale")
		k2.Name = "Super"
		k2.Parent = plate
		big = k2
	end
	if big ~= nil then
		big.Scale = if super then Hit.SUPER_SCALE else 1
	end
	local ic = icons.cell
	p.glyph.ImageRectOffset = Vector2.new(col * ic, 0)
	p.glyph.ImageRectSize = Vector2.new(ic, ic)
	-- the glyph spans ICON_FILL / SHAPE_SCALE of the plate
	local g = ICON_FILL[k + 1] / SHAPE_SCALE[k + 1]
	p.glyph.Size = UDim2.fromScale(g, g)
	local lv = s.level or 1
	if lv >= 2 then
		local l = level_label(p)
		l.Visible = true
		l.Text = if super then "★" .. lv else tostring(lv)
		l.TextColor3 = if super then Color3.fromRGB(255, 209, 102) else Color3.new(1, 1, 1)
	elseif p.level ~= nil then
		p.level.Visible = false
	end
end

--- Construction progress, else (SAM / silo) missile
--- readiness while any missile reloads; nil = no bar.
function StructureLayer.progress(s: any, rt: number): number?
	local at = s.active_tick or 0
	if at > rt then
		local dur = Rules.BUILD_TICKS[s.kind] or 50
		return math.clamp(1 - (at - rt) / math.max(1, dur), 0, 1)
	end
	local shots = s.shots
	-- (a SAM's and a silo's missiles; an airfield rearming, a railgun reloading: Rules.RELOAD_TICKS)
	local reload = Rules.RELOAD_TICKS[s.kind] or 0
	if reload > 0 and shots ~= nil and #shots > 0 then
		local cd = reload
		local slots = math.max(1, s.level or 1)
		local reloading, done = 0, 0.0
		for _, t in shots do
			local e = rt - t
			if e < cd then
				reloading += 1
				done += math.max(0, e) / cd
			end
		end
		if reloading > 0 then
			local r = math.clamp((slots - reloading) / slots + done / slots, 0, 1)
			if r < 1 then
				return r
			end
		end
	end
	return nil
end

function StructureLayer._bar(self: any, p: Plate, progress: number?, x: number, y: number, ppt: number)
	local w = StructureLayer.BAR_W * ppt
	if progress == nil or w < StructureLayer.BAR_MIN_PX then
		if p.bar ~= nil and p.bar_on then
			p.bar.Visible = false
			p.bar_on = false
		end
		return
	end
	local bar, fill = p.bar, p.bar_fill
	if bar == nil or fill == nil then
		local b = Instance.new("Frame")
		b.Name = "Bar"
		b.BorderSizePixel = 0
		b.BackgroundColor3 = Color3.new(0, 0, 0)
		b.ZIndex = StructureLayer.Z + 4
		local f = Instance.new("Frame")
		f.Name = "Fill"
		f.BorderSizePixel = 0
		f.ZIndex = StructureLayer.Z + 5
		f.Parent = b
		b.Parent = self._bar_root
		p.bar, p.bar_fill = b, f
		bar, fill = b, f
	end
	local b = bar :: Frame
	local f = fill :: Frame
	local h = math.max(3, math.round(StructureLayer.BAR_H * ppt))
	local bw = math.max(1, math.round(StructureLayer.BAR_BORDER * ppt))
	local wr = math.round(w)
	-- (each written only when it changed: a pan moves the bar, a reload grows its fill now and then)
	if not p.bar_on then
		p.bar_on = true
		b.Visible = true
	end
	if p.bar_w ~= wr or p.bar_h ~= h then
		p.bar_w, p.bar_h = wr, h
		b.Size = UDim2.fromOffset(wr, h)
	end
	local bx, by = math.round(x - wr / 2), math.round(y + StructureLayer.BAR_OFFSET_Y * ppt)
	if p.bar_x ~= bx or p.bar_y ~= by then
		p.bar_x, p.bar_y = bx, by
		b.Position = UDim2.fromOffset(bx, by)
	end
	local inner = math.max(0, wr - 2 * bw)
	if p.bar_edge ~= bw then
		p.bar_edge = bw
		f.Position = UDim2.fromOffset(bw, bw)
	end
	local fw, fh = math.round(progress * inner), math.max(1, h - 2 * bw)
	if p.fill_w ~= fw or p.fill_h ~= fh then
		p.fill_w, p.fill_h = fw, fh
		f.Size = UDim2.fromOffset(fw, fh)
	end
	local th = StructureLayer.BAR_THRESHOLDS
	local ci = if progress < th[1] then 1 elseif progress < th[2] then 2 elseif progress < th[3] then 3 else 4
	if p.fill_c ~= ci then
		p.fill_c = ci
		f.BackgroundColor3 = StructureLayer.BAR_COLORS[ci]
	end
end

--- One structure's plate at (x, y) (screen px), `size` px: style, size, position (written only when
--- they changed), its progress bar. Returns the progress (nil = no bar).
function StructureLayer._place(
	self: any,
	p: Plate,
	s: any,
	rt: number,
	x: number,
	y: number,
	size: number,
	dots: boolean,
	ppt: number
): number?
	local building = (s.active_tick or 0) > rt
	local sid = s.sid
	if sid ~= nil then
		if building then
			self._was_building[sid] = true
		elseif self._was_building[sid] then
			self._was_building[sid] = nil
			-- Construction reached 100%: trigger crisp completion pop ring
			self._pulses[sid] = { kind = "complete", t0 = FrameClock.now() }
		end
		if self._seen_level[sid] == nil then
			self._seen_level[sid] = s.level or 1
		end
	end
	self:_style(p, s, building)
	local px = math.round(size)
	if p.size ~= px then
		p.size = px
		p.frame.Size = UDim2.fromOffset(px, px)
	end
	if p.glyph_on == dots then
		p.glyph_on = not dots
		p.glyph.Visible = not dots
	end
	local rx, ry = math.round(x), math.round(y)
	if rx ~= p.x or ry ~= p.y then
		p.x, p.y = rx, ry
		p.frame.Position = UDim2.fromOffset(rx, ry)
	end
	local progress = StructureLayer.progress(s, rt)
	self:_bar(p, progress, x, y, ppt)
	return progress
end

--- One structure drawn on its own (between full passes, the camera still): placed when on screen,
--- its plate let go when not or when it is gone. True while it is built or reloads.
function StructureLayer._visit(
	self: any,
	st: any,
	sid: number,
	rt: number,
	base: number,
	dots: boolean,
	ppt: number
): boolean
	local cam = self.view.rig
	local s = st.structures[sid]
	local p = self._plates[sid]
	if s ~= nil then
		local x, y = cam:tile_to_screen(s.tile)
		local size = base * (SHAPE_SCALE[s.kind + 1] or 1.0)
		if cam:on_screen(x, y, size) then
			if p == nil then
				p = self:_acquire()
				self._plates[sid] = p
			end
			local progress = self:_place(p :: Plate, s, rt, x, y, size, dots, ppt)
			return progress ~= nil or (s.active_tick or 0) > rt
		end
	end
	if p ~= nil then
		self:_release(p)
		self._plates[sid] = nil
	end
	return false
end

--- Zoom-gated subtle micro-life rendered in `_bar_root` (`moving_overlay`):
--- SAM green radar sweep, Factory pixel smoke puffs, Silo ready red LED, and 100%/level-up rings.
function StructureLayer._tick_micro(self: any, st: any, rt: number, zoom: number, base: number)
	if zoom < StructureLayer.MICRO_ZOOM then
		self:_hide_micro()
		return
	end
	self._micro_was_on = true
	local now = FrameClock.now()
	local alpha = math.clamp((zoom - StructureLayer.MICRO_ZOOM) / 2.2, 0.15, 1.0)
	local S_SAM, S_FACTORY, S_SILO = Defs.S_SAM, Defs.S_FACTORY, Defs.S_SILO
	local nr, ns, nl, np = 0, 0, 0, 0
	local cap = StructureLayer.MICRO_MAX
	local total = 0

	for sid, p in self._plates do
		local s = st.structures[sid]
		if s == nil then
			continue
		end
		local x, y, sz = p.x, p.y, if p.size > 0 then p.size else base
		-- 1) Completion / Level-up celebration ring
		local pulse = self._pulses[sid]
		if pulse ~= nil then
			local el = now - pulse.t0
			if el >= StructureLayer.PULSE_S then
				self._pulses[sid] = nil
			elseif total < cap then
				total += 1
				np += 1
				local g = self._micro_pulse[np]
				if g == nil then
					local ring = Instance.new("Frame")
					ring.Name = "StructPulse"
					ring.AnchorPoint = Vector2.new(0.5, 0.5)
					ring.BackgroundTransparency = 1
					ring.BorderSizePixel = 0
					ring.ZIndex = StructureLayer.Z + 6
					local c = Instance.new("UICorner")
					c.CornerRadius = UDim.new(0.5, 0)
					c.Parent = ring
					local str = Instance.new("UIStroke")
					str.Thickness = 2.2
					str.Parent = ring
					ring.Parent = self._bar_root
					g = { ring = ring, stroke = str, vis = true }
					self._micro_pulse[np] = g
				end
				if not g.vis then
					g.vis = true
					g.ring.Visible = true
				end
				local f = el / StructureLayer.PULSE_S
				local e = 1 - (1 - f) ^ 3
				local d = math.round(sz * (0.95 + 1.15 * e))
				local is_lvl = pulse.kind == "levelup"
				g.ring.Position = UDim2.fromOffset(x, y)
				g.ring.Size = UDim2.fromOffset(d, d)
				g.stroke.Color = if is_lvl then Color3.fromRGB(250, 204, 21) else Color3.fromRGB(226, 255, 210)
				g.stroke.Transparency = math.clamp(f, 0, 1)
			end
		end

		if (s.active_tick or 0) > rt or total >= cap then
			continue
		end

		-- 2) SAM Launcher: subtle sweeping green radar ring + rotating arm
		if s.kind == S_SAM then
			total += 1
			nr += 1
			local g = self._micro_radar[nr]
			if g == nil then
				local ring = Instance.new("Frame")
				ring.Name = "SamRadar"
				ring.AnchorPoint = Vector2.new(0.5, 0.5)
				ring.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
				ring.BackgroundTransparency = 0.94
				ring.BorderSizePixel = 0
				ring.ZIndex = StructureLayer.Z - 1
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.5, 0)
				c.Parent = ring
				local str = Instance.new("UIStroke")
				str.Color = Color3.fromRGB(34, 197, 94)
				str.Thickness = 1.2
				str.Parent = ring
				ring.Parent = self._bar_root

				local arm = Instance.new("Frame")
				arm.Name = "SamArm"
				-- Roblox rotates GuiObjects around geometric center (0.5, 0.5), so center-anchor
				-- and position the arm's midpoint at (x + cos(ang)*rad*0.5, y + sin(ang)*rad*0.5).
				arm.AnchorPoint = Vector2.new(0.5, 0.5)
				arm.BackgroundColor3 = Color3.fromRGB(134, 239, 172)
				arm.BorderSizePixel = 0
				arm.ZIndex = StructureLayer.Z
				arm.Parent = self._bar_root

				g = { ring = ring, stroke = str, arm = arm, vis = true, rx = -1, ry = -1, rad = -1 }
				self._micro_radar[nr] = g
			end
			if not g.vis then
				g.vis = true
				g.ring.Visible = true
				g.arm.Visible = true
			end
			local rad = math.max(18, math.round(sz * 1.05))
			local ang = (now * 2.1 + (sid % 7) * 0.9) % (math.pi * 2)
			if g.rx ~= x or g.ry ~= y then
				g.rx, g.ry = x, y
				g.ring.Position = UDim2.fromOffset(x, y)
			end
			if g.rad ~= rad then
				g.rad = rad
				g.ring.Size = UDim2.fromOffset(rad * 2, rad * 2)
				g.arm.Size = UDim2.fromOffset(rad, 2)
			end
			g.ring.BackgroundTransparency = 1 - 0.08 * alpha
			g.stroke.Transparency = 1 - 0.45 * alpha
			g.arm.Position = UDim2.fromOffset(
				math.round(x + math.cos(ang) * rad * 0.5),
				math.round(y + math.sin(ang) * rad * 0.5)
			)
			g.arm.Rotation = math.deg(ang)
			g.arm.BackgroundTransparency = 1 - 0.72 * alpha

		-- 3) Factory: minimalist rising pixel-crisp smoke puffs
		elseif s.kind == S_FACTORY then
			total += 1
			ns += 1
			local g = self._micro_smoke[ns]
			if g == nil then
				local function puff(name: string): Frame
					local f = Instance.new("Frame")
					f.Name = name
					f.AnchorPoint = Vector2.new(0.5, 0.5)
					f.BackgroundColor3 = Color3.fromRGB(241, 245, 249)
					f.BorderSizePixel = 0
					f.ZIndex = StructureLayer.Z + 4
					f.Parent = self._bar_root
					return f
				end
				g = { p1 = puff("Smoke1"), p2 = puff("Smoke2"), vis = true }
				self._micro_smoke[ns] = g
			end
			if not g.vis then
				g.vis = true
				g.p1.Visible = true
				g.p2.Visible = true
			end
			local function place_puff(f: Frame, phase: number)
				local p0 = (now * 0.65 + phase + (sid % 5) * 0.17) % 1
				local px = x + sz * 0.18 + math.sin(p0 * 5.0) * 3 + p0 * 5
				local py = y - sz * 0.35 - p0 * (sz * 0.72)
				local ps = math.max(3, math.round(3 + p0 * 4))
				f.Position = UDim2.fromOffset(math.round(px), math.round(py))
				f.Size = UDim2.fromOffset(ps, ps)
				f.BackgroundTransparency = math.clamp(1 - (1 - p0) * 0.72 * alpha, 0, 1)
			end
			place_puff(g.p1, 0.0)
			place_puff(g.p2, 0.5)

		-- 4) Missile Silo: crisp pulsing red "Nuke Ready" LED when at least 1 slot is armed
		elseif s.kind == S_SILO then
			local ready = StructureLayer.progress(s, rt) == nil
			if ready then
				total += 1
				nl += 1
				local g = self._micro_led[nl]
				if g == nil then
					local halo = Instance.new("Frame")
					halo.Name = "SiloHalo"
					halo.AnchorPoint = Vector2.new(0.5, 0.5)
					halo.BackgroundTransparency = 1
					halo.BorderSizePixel = 0
					halo.ZIndex = StructureLayer.Z + 5
					local hc = Instance.new("UICorner")
					hc.CornerRadius = UDim.new(0.5, 0)
					hc.Parent = halo
					local hs = Instance.new("UIStroke")
					hs.Color = Color3.fromRGB(239, 68, 68)
					hs.Thickness = 1.4
					hs.Parent = halo
					halo.Parent = self._bar_root

					local dot = Instance.new("Frame")
					dot.Name = "SiloLed"
					dot.AnchorPoint = Vector2.new(0.5, 0.5)
					dot.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
					dot.BorderSizePixel = 0
					dot.Size = UDim2.fromOffset(6, 6)
					dot.ZIndex = StructureLayer.Z + 6
					local dc = Instance.new("UICorner")
					dc.CornerRadius = UDim.new(0.5, 0)
					dc.Parent = dot
					dot.Parent = self._bar_root

					g = { dot = dot, halo = halo, stroke = hs, vis = true }
					self._micro_led[nl] = g
				end
				if not g.vis then
					g.vis = true
					g.dot.Visible = true
					g.halo.Visible = true
				end
				local pulse_v = 0.5 + 0.5 * math.sin(now * 6.5 + sid)
				local lx, ly = math.round(x + sz * 0.34), math.round(y - sz * 0.34)
				local hd = math.round(8 + pulse_v * 7)
				g.dot.Position = UDim2.fromOffset(lx, ly)
				g.dot.BackgroundTransparency = math.clamp(1 - alpha, 0, 1)
				g.halo.Position = UDim2.fromOffset(lx, ly)
				g.halo.Size = UDim2.fromOffset(hd, hd)
				g.stroke.Transparency = math.clamp(1 - pulse_v * 0.8 * alpha, 0, 1)
			end
		end
	end

	for i = nr + 1, #self._micro_radar do
		local g = self._micro_radar[i]
		if g.vis then
			g.vis = false
			g.ring.Visible = false
			g.arm.Visible = false
		end
	end
	for i = ns + 1, #self._micro_smoke do
		local g = self._micro_smoke[i]
		if g.vis then
			g.vis = false
			g.p1.Visible = false
			g.p2.Visible = false
		end
	end
	for i = nl + 1, #self._micro_led do
		local g = self._micro_led[i]
		if g.vis then
			g.vis = false
			g.dot.Visible = false
			g.halo.Visible = false
		end
	end
	for i = np + 1, #self._micro_pulse do
		local g = self._micro_pulse[i]
		if g.vis then
			g.vis = false
			g.ring.Visible = false
		end
	end
end

function StructureLayer.structure_at_screen(self: any, pos: Vector2): number?
	return if self._state then Hit.nearest(self._plates, self._state.special_sid, pos) else nil
end

function StructureLayer.tick(self: any, _dt: number)
	local st = self._state
	if st == nil then
		return
	end
	-- (a structure added, captured, removed, upgraded or starting to reload is drawn again on its own
	-- next frame: on_structure_* above, forwarded from GameState's signals)
	local cam = self.view.rig
	local rt = st.render_tick or st.tick or 0
	local k = tonumber(st.map and st.map.k_lin) or Rules.K_LIN
	-- the zoom: device px per full-size tile
	local zoom = cam.scale / k * StructureLayer.DEVICE_RATIO
	local icon_scale
	if zoom <= StructureLayer.DOTS_ZOOM then
		icon_scale = StructureLayer.DOT_SCALE
	elseif zoom >= StructureLayer.GROW_ZOOM then
		icon_scale = zoom / StructureLayer.GROW_ZOOM
	else
		icon_scale = math.min(1.0, zoom / StructureLayer.SCALE_FACTOR_OUT)
	end
	local dots = zoom <= StructureLayer.DOTS_ZOOM
	local base = StructureLayer.ICON_SIZE * icon_scale
	local ppt = cam.scale / k
	-- (the one-image atlas arrived: every plate is styled again)
	if one_ready ~= self._one_seen then
		self._one_seen = one_ready
		self._dirty = true
	end
	local anim = self._anim
	local touched = self._touched
	if not self._dirty and cam.version == self._cam_version then
		-- nothing moved: only the plates being built or reloading change (their bar, and their
		-- style once finished) — late games always have some, and redrawing every plate each frame
		-- cost the most there — and those a structure event named (added, captured, removed,
		-- upgraded, a missile fired)
		for sid in touched do
			anim[sid] = true
		end
		table.clear(touched)
		for sid in anim do
			if not self:_visit(st, sid, rt, base, dots, ppt) then
				anim[sid] = nil
			end
		end
		self:_tick_micro(st, rt, zoom, base)
		return
	end
	self._dirty = false
	self._cam_version = cam.version
	table.clear(touched)
	table.clear(anim)
	local pass = self._pass + 1
	self._pass = pass
	-- (MapCamera.tile_to_screen and on_screen worked out here, the same sums: every structure on the
	-- map goes through them on every frame of a pan or a pinch, and off the screen that is all it
	-- costs; two method calls each were most of it on a phone, which runs Luau without native code)
	local ax, ay = cam:anchor()
	local sc, cu, cv, W = cam.scale, cam.cu, cam.cv, cam.W
	local vp = cam:viewport_size()
	local vw, vh = vp.X, vp.Y
	local plates = self._plates
	for sid, s in st.structures do
		local tile = s.tile
		local x = ax + (tile % W + 0.5 - cu) * sc
		local y = ay + (tile // W + 0.5 - cv) * sc
		local size = base * (SHAPE_SCALE[s.kind + 1] or 1.0)
		if not (x >= -size and y >= -size and x <= vw + size and y <= vh + size) then
			continue
		end
		local p = plates[sid]
		if p == nil then
			p = self:_acquire()
			plates[sid] = p
		end
		p.pass = pass
		local progress = self:_place(p, s, rt, x, y, size, dots, ppt)
		if progress ~= nil or (s.active_tick or 0) > rt then
			anim[sid] = true
		end
	end
	for sid, p in plates do
		if p.pass ~= pass then
			self:_release(p)
			plates[sid] = nil
		end
	end
	self:_tick_micro(st, rt, zoom, base)
end

return StructureLayer
