--!nonstrict
-- Quick Tactical Ping & Emote HUD control (DESIGN_PRINCIPLES.md).
--
-- Compact toggle pill ("Pings [G]") visible only during active play. Opening it reveals:
--   * 4 one-tap Tactical Pings (Atacar / Defender / Nuke / Tregua) — clicking one arms 1-tap map
--     placement on the next clicked tile (hotkeys 1–4 when open);
--   * 4 quick Nation Emotes (GG / Bandera / Corona / Calavera) — instant bubble over your nation.
-- Built as a lightweight Roblox GuiObject attached under UIRoot's HUD so it works smoothly on both
-- desktop and touch devices without altering CommandBar's layout.
local UserInputService = if typeof(game) == "Instance" then game:GetService("UserInputService") else nil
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

	local root = Instance.new("Frame")
	root.Name = "PingWheel"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(1, 0.5)
	root.Position = UDim2.new(1, -14, 0.5, 0)
	root.Size = UDim2.fromOffset(180, 260)
	root.ZIndex = 40
	root.Visible = false
	root.Parent = parent_gui
	self.gui = root

	-- Compact launcher pill
	local toggle = Instance.new("TextButton")
	toggle.Name = "Toggle"
	toggle.AnchorPoint = Vector2.new(1, 0.5)
	toggle.Position = UDim2.new(1, 0, 0.5, 0)
	toggle.Size = UDim2.fromOffset(92, 34)
	toggle.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	toggle.BackgroundTransparency = 0.12
	toggle.BorderSizePixel = 0
	toggle.FontFace = FONT_B
	toggle.TextSize = 12
	toggle.TextColor3 = Color3.fromRGB(248, 250, 252)
	toggle.Text = Locale.t("pings_btn")
	toggle.AutoButtonColor = true
	toggle.ZIndex = 41
	local tc = Instance.new("UICorner")
	tc.CornerRadius = UDim.new(0, 9)
	tc.Parent = toggle
	local ts = Instance.new("UIStroke")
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
	drawer.AnchorPoint = Vector2.new(1, 0.5)
	drawer.Position = UDim2.new(1, 0, 0.5, 0)
	drawer.AutomaticSize = Enum.AutomaticSize.Y
	drawer.Size = UDim2.fromOffset(172, 0)
	drawer.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	drawer.BackgroundTransparency = 0.08
	drawer.BorderSizePixel = 0
	drawer.Visible = false
	drawer.ZIndex = 42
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
		l.ZIndex = 43
		l.Parent = drawer
	end

	header(Locale.t("pings_header"))
	for _, p in Emotes.PINGS do
		local btn = Instance.new("TextButton")
		btn.Name = "Ping_" .. p.kind
		btn.Size = UDim2.new(1, 0, 0, 28)
		btn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		btn.BorderSizePixel = 0
		btn.FontFace = FONT_B
		btn.TextSize = 12
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextColor3 = Color3.fromRGB(248, 250, 252)
		btn.Text = string.format("  %s  %s [%d]", p.glyph, Emotes.ping_short(p.kind), p.hotkey)
		btn.ZIndex = 43
		local bc = Instance.new("UICorner")
		bc.CornerRadius = UDim.new(0, 6)
		bc.Parent = btn
		local bs = Instance.new("UIStroke")
		bs.Thickness = 1.2
		bs.Color = Emotes.color3(p.color)
		bs.Transparency = 0.25
		bs.Parent = btn
		btn.Parent = drawer
		btn.MouseButton1Click:Connect(function()
			self:arm_ping(p.kind)
		end)
	end

	header(Locale.t("emotes_header"))
	local erow = Instance.new("Frame")
	erow.BackgroundTransparency = 1
	erow.Size = UDim2.new(1, 0, 0, 32)
	erow.ZIndex = 43
	local elist = Instance.new("UIListLayout")
	elist.FillDirection = Enum.FillDirection.Horizontal
	elist.HorizontalAlignment = Enum.HorizontalAlignment.Center
	elist.Padding = UDim.new(0, 5)
	elist.Parent = erow
	erow.Parent = drawer

	local quick_emotes = { "emote_gg", "emote_white_flag", "emote_crown", "emote_skull" }
	for _, eid in quick_emotes do
		local def = Emotes.emote(eid)
		if def ~= nil then
			local eb = Instance.new("TextButton")
			eb.Name = eid
			eb.Size = UDim2.fromOffset(34, 30)
			eb.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
			eb.BorderSizePixel = 0
			eb.FontFace = FONT_B
			eb.TextSize = 13
			eb.TextColor3 = Emotes.color3(def.accent)
			eb.Text = def.glyph
			eb.ZIndex = 44
			local ec = Instance.new("UICorner")
			ec.CornerRadius = UDim.new(0, 7)
			ec.Parent = eb
			eb.Parent = erow
			eb.MouseButton1Click:Connect(function()
				self:fire_emote(eid)
			end)
		end
	end

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.Size = UDim2.new(1, 0, 0, 22)
	close.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
	close.BorderSizePixel = 0
	close.FontFace = FONT_M
	close.TextSize = 11
	close.TextColor3 = Color3.fromRGB(203, 213, 225)
	close.Text = Locale.t("close_esc")
	close.ZIndex = 43
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 6)
	cc.Parent = close
	close.Parent = drawer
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

	if UserInputService ~= nil then
		table.insert(
			self._conns,
			UserInputService.InputBegan:Connect(function(io: InputObject, gpe: boolean)
				if gpe or not self.visible then
					return
				end
				if io.KeyCode == Enum.KeyCode.G then
					if self.armed_ping ~= nil then
						self:cancel_arm()
					else
						self:set_open(not self.open)
					end
				elseif io.KeyCode == Enum.KeyCode.Escape then
					self:cancel_arm()
					self:set_open(false)
				elseif self.open then
					local map_keys = {
						[Enum.KeyCode.One] = "attack",
						[Enum.KeyCode.Two] = "defend",
						[Enum.KeyCode.Three] = "nuke_warn",
						[Enum.KeyCode.Four] = "truce",
					}
					local k = map_keys[io.KeyCode]
					if k ~= nil then
						self:arm_ping(k)
					end
				end
			end)
		)
	end

	return self
end

function PingWheel.set_visible(self: any, on: boolean)
	self.visible = on
	if self.gui ~= nil then
		self.gui.Visible = on
	end
	if not on then
		self:cancel_arm()
		self:set_open(false)
	end
end

function PingWheel.set_open(self: any, on: boolean)
	self.open = on
	if self._drawer ~= nil then
		self._drawer.Visible = on
	end
	if self._toggle ~= nil then
		self._toggle.Visible = not on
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
		self._toggle.Text = Locale.t("pings_btn")
		self._toggle_stroke.Color = Color3.fromRGB(56, 189, 248)
	end
end

--- Called by UIRoot when a map tile is clicked. Returns true when a tactical ping consumed the click.
function PingWheel.consume_click(self: any, tile: number): boolean
	if self.armed_ping == nil or tile < 0 then
		return false
	end
	local kind = self.armed_ping
	self:cancel_arm()
	local s = self.ctx and self.ctx.session
	if s ~= nil and type(s.send_ping) == "function" then
		s:send_ping(kind, tile)
	end
	if self.ctx ~= nil and type(self.ctx.sfx) == "function" then
		self.ctx:sfx("order_ack")
	end
	return true
end

function PingWheel.fire_emote(self: any, emote_id: string)
	self:set_open(false)
	local s = self.ctx and self.ctx.session
	if s ~= nil and type(s.send_emote) == "function" then
		s:send_emote(emote_id)
	end
	if self.ctx ~= nil and type(self.ctx.sfx) == "function" then
		self.ctx:sfx("click", -2.0, 0.03)
	end
end

function PingWheel.destroy(self: any)
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	if self.gui ~= nil then
		self.gui:Destroy()
	end
end

return PingWheel
