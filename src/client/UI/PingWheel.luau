--!nonstrict
-- Quick Tactical Ping & Emote HUD control (DESIGN_PRINCIPLES.md).
--
-- Compact toggle pill ("◎ Pings [G]") anchored on the LEFT edge (clear of Leaderboard, AttacksPanel,
-- and CommandBar). Opening it reveals:
--   * 4 one-tap Tactical Pings (Atacar / Defender / Nuke / Tregua) — hotkeys 1–4 routed safely via
--     UIInteract._on_key so they NEVER collide with build hotkeys 1–0;
--   * Free starter Emotes + any unlocked collectible Emotes from the player's inventory.
local Emotes: any = if typeof(game) == "Instance"
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Emotes)
	else (require :: any)("../../shared/Data/Emotes")
local Locale: any = if typeof(game) == "Instance"
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else (require :: any)("../../shared/Data/Locale")

local PingWheel = {}
PingWheel.__index = PingWheel

local FONT_B = Font.fromId(12187365977, Enum.FontWeight.Bold)
local FONT_M = Font.fromId(12187365977, Enum.FontWeight.Medium)

local PING_KEYS = {
	[Enum.KeyCode.One] = "attack",
	[Enum.KeyCode.Two] = "defend",
	[Enum.KeyCode.Three] = "nuke_warn",
	[Enum.KeyCode.Four] = "truce",
}

function PingWheel.new(ctx: any, parent_gui: Instance?)
	local self = setmetatable({}, PingWheel) :: any
	self.ctx = ctx
	self.open = false
	self.armed_ping = nil :: string?
	self.visible = false
	self._conns = {} :: { any }

	if typeof(game) ~= "Instance" or parent_gui == nil then
		return self
	end

	-- Anchored LEFT edge, clear of right-side Leaderboard/AttacksPanel and bottom CommandBar.
	local root = Instance.new("Frame")
	root.Name = "PingWheel"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0, 0.5)
	root.Position = UDim2.new(0, 14, 0.44, 0)
	root.Size = UDim2.fromOffset(180, 260)
	root.ZIndex = 20
	root.Visible = false
	root.Parent = parent_gui
	self.gui = root

	local scale = Instance.new("UIScale")
	scale.Scale = 1
	scale.Parent = root
	self._scale = scale

	-- Compact launcher pill
	local toggle = Instance.new("TextButton")
	toggle.Name = "Toggle"
	toggle.AnchorPoint = Vector2.new(0, 0.5)
	toggle.Position = UDim2.new(0, 0, 0.5, 0)
	local touch = ctx ~= nil and (ctx.touch == true or ctx.touch_device == true)
	self._touch = touch
	toggle.Size = if touch then UDim2.fromOffset(92, 42) else UDim2.fromOffset(96, 32) -- (del tamaño de un dedo)
	toggle.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	toggle.BackgroundTransparency = 0.12
	toggle.BorderSizePixel = 0
	toggle.FontFace = FONT_B
	toggle.TextSize = 12
	toggle.TextColor3 = Color3.fromRGB(248, 250, 252)
	self._label = if touch then "◎ Pings" else Locale.t("pings_btn")
	toggle.Text = self._label
	toggle.AutoButtonColor = true
	toggle.ZIndex = 21
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 9)
	tc.Parent = toggle
	local ts = Instance.new("UIStroke")
	ts.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	ts.Thickness = 1.4
	ts.Color = Color3.fromRGB(56, 189, 248)
	ts.Transparency = 0.35
	ts.Parent = toggle
	toggle.Parent = root
	self._toggle = toggle
	self._toggle_stroke = ts

	-- Expandable quick drawer (pings + emotes)
	local drawer = Instance.new("Frame")
	drawer.Name = "Drawer"
	drawer.AnchorPoint = Vector2.new(0, 0.5)
	drawer.Position = UDim2.new(0, 0, 0.5, 0)
	drawer.AutomaticSize = Enum.AutomaticSize.Y
	drawer.Size = UDim2.fromOffset(176, 0)
	drawer.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	drawer.BackgroundTransparency = 0.08
	drawer.BorderSizePixel = 0
	drawer.Active = true
	drawer.Visible = false
	drawer.ZIndex = 22
	local dc = Instance.new("UICorner")
	dc.CornerRadius = UDim.new(0, 10)
	dc.Parent = drawer
	local ds = Instance.new("UIStroke")
	ds.Thickness = 1.4
	ds.Color = Color3.fromRGB(148, 163, 184)
	ds.Transparency = 0.5
	ds.Parent = drawer
	local dpad = Instance.new("UIPadding")
	dpad.PaddingLeft = UDim.new(0, 8)
	dpad.PaddingRight = UDim.new(0, 8)
	dpad.PaddingTop = UDim.new(0, 8)
	dpad.PaddingBottom = UDim.new(0, 8)
	dpad.Parent = drawer
	local dlist = Instance.new("UIListLayout")
	dlist.Padding = UDim.new(0, 5)
	dlist.SortOrder = Enum.SortOrder.LayoutOrder
	dlist.Parent = drawer
	drawer.Parent = root
	self._drawer = drawer

	local function header(text: string)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.new(1, 0, 0, 14)
		l.FontFace = FONT_B
		l.TextSize = 10
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextColor3 = Color3.fromRGB(148, 163, 184)
		l.Text = text
		l.ZIndex = 23
		l.Parent = drawer
	end

	if not touch then -- (en el celular el lugar es para los botones)
		header(Locale.t("pings_header"))
	end
	for _, p in Emotes.PINGS do
		local btn = Instance.new("TextButton")
		btn.Name = "Ping_" .. p.kind
		btn.Size = UDim2.new(1, 0, 0, if touch then 34 else 26)
		btn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		btn.BorderSizePixel = 0
		btn.FontFace = FONT_B
		btn.TextSize = 12
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextColor3 = Color3.fromRGB(248, 250, 252)
		btn.Text = string.format("  %s  %s", p.glyph, Emotes.ping_short(p.kind)) .. (if touch then "" else string.format("  [%d]", p.hotkey))
		btn.ZIndex = 23
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 6)
		bc.Parent = btn
		local bs = Instance.new("UIStroke")
		bs.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		bs.Thickness = 1.2
		bs.Color = Emotes.color3(p.color)
		bs.Transparency = 0.25
		bs.Parent = btn
		btn.Parent = drawer
		btn.MouseButton1Click:Connect(function()
			self:arm_ping(p.kind)
		end)
	end

	if not touch then
		header(Locale.t("emotes_header"))
	end
	local erow = Instance.new("Frame")
	erow.Name = "EmoteGrid"
	erow.BackgroundTransparency = 1
	erow.AutomaticSize = Enum.AutomaticSize.Y
	erow.Size = UDim2.new(1, 0, 0, 30)
	erow.ZIndex = 23
	local egrid = Instance.new("UIGridLayout")
	egrid.CellSize = UDim2.fromOffset(35, if touch then 34 else 28)
	egrid.CellPadding = UDim2.fromOffset(4, 4)
	egrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	egrid.SortOrder = Enum.SortOrder.LayoutOrder
	egrid.Parent = erow
	erow.Parent = drawer
	self._erow = erow

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Size = UDim2.new(1, 0, 0, if touch then 32 else 22)
	close.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
	close.BorderSizePixel = 0
	close.FontFace = FONT_M
	close.TextSize = 11
	close.TextColor3 = Color3.fromRGB(203, 213, 225)
	close.Text = if touch then "Close" else Locale.t("close_esc")
	close.ZIndex = 23
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 6)
	cc.Parent = close
	close.Parent = drawer
	-- (en el orden en que se crearon: titulo, avisos, titulo, gestos, cerrar)
	for i, ch in drawer:GetChildren() do
		if ch:IsA("GuiObject") then
			ch.LayoutOrder = i
		end
	end
	close.MouseButton1Click:Connect(function()
		self:set_open(false)
	end)

	toggle.MouseButton1Click:Connect(function()
		if self.armed_ping ~= nil then
			self:cancel_arm()
		else
			self:set_open(not self.open)
		end
	end)

	self:refresh_emotes()
	return self
end

--- Rebuild quick-emote buttons showing all free starter emotes plus any unlocked collectible emotes.
function PingWheel.refresh_emotes(self: any)
	local erow = self._erow
	if erow == nil then
		return
	end
	for _, ch in erow:GetChildren() do
		if ch:IsA("TextButton") then
			ch:Destroy()
		end
	end
	local s = self.ctx and self.ctx.session
	local owned = if s ~= nil and type(s.inventory) == "table" and type(s.inventory.owned) == "table"
		then s.inventory.owned
		else {}
	local idx = 0
	for _, def in Emotes.LIST do
		if def.free or owned[def.id] == true then
			idx += 1
			local eb = Instance.new("TextButton")
			eb.Name = def.id
			eb.LayoutOrder = idx
			eb.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
			eb.BorderSizePixel = 0
			eb.FontFace = FONT_B
			eb.TextSize = 13
			eb.TextColor3 = Emotes.color3(def.accent)
			eb.Text = def.glyph
			eb.ZIndex = 24
			local ec = Instance.new("UICorner")
			ec.CornerRadius = UDim.new(0, 7)
			ec.Parent = eb
			eb.Parent = erow
			local eid = def.id
			eb.MouseButton1Click:Connect(function()
				self:fire_emote(eid)
			end)
		end
	end
end

--- Fit cleanly into safe insets and shrink slightly on compact landscape phones.
function PingWheel.apply_layout(self: any)
	if self.gui == nil or self.ctx == nil then
		return
	end
	local ctx = self.ctx
	local area = ctx:clear_rect()
	local left_x = math.floor(math.max(12, area.Min.X + 10))
	local mid_y = math.floor(area.Min.Y + area.Height * 0.44)
	-- (abierto, el panel entero queda adentro de la pantalla)
	if self.open and self._drawer ~= nil then
		local h = self._drawer.AbsoluteSize.Y / 2 + 4
		mid_y = math.floor(math.max(math.min(mid_y, area.Max.Y - h), area.Min.Y + h))
	end
	self.gui.Position = UDim2.fromOffset(left_x, mid_y)
	if self._scale ~= nil then
		local k = if area.Height < 420 and not self._touch then math.clamp(area.Height / 420, 0.72, 1.0) else 1.0
		self._scale.Scale = k
	end
end

--- Routed by UIInteract._on_key BEFORE build hotkeys 1–0 so pressing 1–4 while PingWheel is open
--- never simultaneously triggers City/Port/Factory/Defense build aim mode.
function PingWheel.handle_key(self: any, key: Enum.KeyCode): boolean
	if not self.visible then
		return false
	end
	if key == Enum.KeyCode.G then
		if self.armed_ping ~= nil then
			self:cancel_arm()
		else
			self:set_open(not self.open)
		end
		return true
	end
	if self.open then
		local k = PING_KEYS[key]
		if k ~= nil then
			self:arm_ping(k)
			return true
		end
	end
	return false
end

--- En el celular la tarjeta de ataque puede caer encima: mientras esta abierta, el boton no se ve.
function PingWheel.set_covered(self: any, covered: boolean)
	if covered == (self._covered == true) then
		return
	end
	self._covered = covered
	if self.gui ~= nil then
		self.gui.Visible = self.visible and not covered
	end
end

function PingWheel.set_visible(self: any, on: boolean)
	self.visible = on
	if self.gui ~= nil then
		self.gui.Visible = on and self._covered ~= true
	end
	if on then
		self:apply_layout()
	else
		self:cancel_arm()
		self:set_open(false)
	end
end

function PingWheel.set_open(self: any, on: boolean)
	self.open = on
	if on then
		self:refresh_emotes()
		self:apply_layout()
	end
	if self._drawer ~= nil then
		self._drawer.Visible = on
	end
	if self._toggle ~= nil then
		self._toggle.Visible = not on
	end
	if on then
		task.defer(function() -- (el alto del panel se sabe recien al dibujarlo)
			if self.gui ~= nil and self.open then
				self:apply_layout()
			end
		end)
	end
end

function PingWheel.arm_ping(self: any, kind: string)
	local def = Emotes.ping(kind)
	if def == nil then
		return
	end
	self.armed_ping = kind
	self:set_open(false)
	if self._toggle ~= nil then
		self._toggle.Text = Locale.t("pings_tap_map", Emotes.ping_short(def.kind))
		self._toggle_stroke.Color = Emotes.color3(def.color)
	end
end

function PingWheel.cancel_arm(self: any)
	self.armed_ping = nil
	if self._toggle ~= nil then
		self._toggle.Text = self._label
		self._toggle_stroke.Color = Color3.fromRGB(56, 189, 248)
	end
end

--- Called by UIInteract on map click. Returns true if the click was consumed to place a ping.
function PingWheel.try_consume_tile(self: any, tile: number): boolean
	local kind = self.armed_ping
	if kind == nil or tile < 0 then
		return false
	end
	self:cancel_arm()
	local s = self.ctx and self.ctx.session
	if s ~= nil and type(s.send_ping) == "function" then
		s:send_ping(kind, tile)
	end
	return true
end
PingWheel.consume_click = PingWheel.try_consume_tile

function PingWheel.fire_emote(self: any, emote_id: string)
	self:set_open(false)
	local s = self.ctx and self.ctx.session
	if s ~= nil and type(s.send_emote) == "function" then
		s:send_emote(emote_id)
		if self.ctx ~= nil and type(self.ctx.sfx) == "function" then
			self.ctx:sfx("click", -4.0)
		end
	end
end

function PingWheel.destroy(self: any)
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.gui ~= nil then
		self.gui:Destroy()
		self.gui = nil
	end
end

return PingWheel
