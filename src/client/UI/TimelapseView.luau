--!nonstrict
-- Match Map Timelapse Player & MVP Awards Modal (ROADMAP.md).
--
-- Attached cleanly to GameOver: offers a sleek "▶ Timelapse & MVP" button whenever a match has
-- recorded frames. Opening it replays the full map evolution at 6–8 seconds on a pixel-crisp
-- 128 x 64 EditableImage with Play/Pause, 1x/2x speed toggle, progress bar, and MVP Award cards.
local IS_ROBLOX = typeof(game) == "Instance"
local AssetService = if IS_ROBLOX then game:GetService("AssetService") else nil :: any
local RunService = if IS_ROBLOX then game:GetService("RunService") else nil :: any
local Locale: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else (require :: any)("../../shared/Data/Locale")

local TimelapseView = {}
TimelapseView.__index = TimelapseView

local FONT_B = Font.fromId(12187365977, Enum.FontWeight.Bold)
local FONT_M = Font.fromId(12187365977, Enum.FontWeight.Medium)
local TW, TH = 128, 64

function TimelapseView.new(ctx: any, parent_gui: Instance?)
	local self = setmetatable({}, TimelapseView) :: any
	self.ctx = ctx
	self.is_open = false
	self._playing = true
	self._speed = 1.0
	self._cursor = 1.0
	self._drawn_idx = -1
	self._recorder = nil :: any
	self._img = nil :: EditableImage?
	self._buf = buffer.create(TW * TH * 4)
	self._conn = nil :: any

	if not IS_ROBLOX or parent_gui == nil then
		return self
	end

	-- Non-intrusive launcher pill at bottom-right of GameOver
	local btn = Instance.new("TextButton")
	btn.Name = "TimelapseBtn"
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, -18, 1, -18)
	btn.Size = UDim2.fromOffset(172, 38)
	btn.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.FontFace = FONT_B
	btn.TextSize = 13
	btn.TextColor3 = Color3.fromRGB(56, 189, 248)
	btn.Text = "▶ Timelapse & MVP"
	btn.Visible = false
	btn.ZIndex = 75
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 10)
	bc.Parent = btn
	local bs = Instance.new("UIStroke")
	bs.Thickness = 1.5
	bs.Color = Color3.fromRGB(56, 189, 248)
	bs.Transparency = 0.25
	bs.Parent = btn
	btn.Parent = parent_gui
	self._btn = btn

	-- Modal overlay
	local dim = Instance.new("TextButton")
	dim.Name = "TimelapseModal"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
	dim.BackgroundTransparency = 0.25
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.Visible = false
	dim.ZIndex = 80
	dim.Parent = parent_gui
	self._dim = dim

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(520, 0)
	card.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	card.BackgroundTransparency = 0.03
	card.BorderSizePixel = 0
	card.ZIndex = 81
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 14)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Thickness = 1.6
	cs.Color = Color3.fromRGB(56, 189, 248)
	cs.Transparency = 0.35
	cs.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = card
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 10)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = card
	card.Parent = dim

	-- Header
	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 28)
	head.LayoutOrder = 1
	head.ZIndex = 82
	head.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -34, 1, 0)
	title.FontFace = FONT_B
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(248, 250, 252)
	title.Text = Locale.t("timelapse_title")
	title.ZIndex = 82
	title.Parent = head

	local close = Instance.new("TextButton")
	close.AnchorPoint = Vector2.new(1, 0.5)
	close.Position = UDim2.new(1, 0, 0.5, 0)
	close.Size = UDim2.fromOffset(28, 28)
	close.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	close.BorderSizePixel = 0
	close.FontFace = FONT_B
	close.TextSize = 13
	close.TextColor3 = Color3.fromRGB(226, 232, 240)
	close.Text = "✕"
	close.ZIndex = 83
	local clc = Instance.new("UICorner")
	clc.CornerRadius = UDim.new(0, 7)
	clc.Parent = close
	close.Parent = head

	-- Pixel-crisp EditableImage viewport (2:1 aspect ratio)
	local screen = Instance.new("ImageLabel")
	screen.Name = "MapReplay"
	screen.Size = UDim2.new(1, 0, 0, 244)
	screen.BackgroundColor3 = Color3.fromRGB(71, 133, 181)
	screen.BorderSizePixel = 0
	screen.ScaleType = Enum.ScaleType.Fit
	screen.ResampleMode = Enum.ResamplerMode.Pixelated
	screen.LayoutOrder = 2
	screen.ZIndex = 82
	local sc = Instance.new("UICorner")
	sc.CornerRadius = UDim.new(0, 8)
	sc.Parent = screen
	screen.Parent = card
	self._screen = screen

	-- Progress bar + playback controls
	local ctrl = Instance.new("Frame")
	ctrl.BackgroundTransparency = 1
	ctrl.Size = UDim2.new(1, 0, 0, 30)
	ctrl.LayoutOrder = 3
	ctrl.ZIndex = 82
	ctrl.Parent = card

	local play_btn = Instance.new("TextButton")
	play_btn.Size = UDim2.fromOffset(78, 28)
	play_btn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	play_btn.BorderSizePixel = 0
	play_btn.FontFace = FONT_B
	play_btn.TextSize = 12
	play_btn.TextColor3 = Color3.fromRGB(248, 250, 252)
	play_btn.Text = Locale.t("timelapse_pause")
	play_btn.ZIndex = 83
	local pbc = Instance.new("UICorner")
	pbc.CornerRadius = UDim.new(0, 7)
	pbc.Parent = play_btn
	play_btn.Parent = ctrl
	self._play_btn = play_btn

	local spd_btn = Instance.new("TextButton")
	spd_btn.Position = UDim2.fromOffset(84, 0)
	spd_btn.Size = UDim2.fromOffset(44, 28)
	spd_btn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	spd_btn.BorderSizePixel = 0
	spd_btn.FontFace = FONT_B
	spd_btn.TextSize = 12
	spd_btn.TextColor3 = Color3.fromRGB(56, 189, 248)
	spd_btn.Text = "1x"
	spd_btn.ZIndex = 83
	local sbc = Instance.new("UICorner")
	sbc.CornerRadius = UDim.new(0, 7)
	sbc.Parent = spd_btn
	spd_btn.Parent = ctrl
	self._spd_btn = spd_btn

	local bar_bg = Instance.new("Frame")
	bar_bg.AnchorPoint = Vector2.new(0, 0.5)
	bar_bg.Position = UDim2.new(0, 138, 0.5, 0)
	bar_bg.Size = UDim2.new(1, -138, 0, 8)
	bar_bg.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	bar_bg.BorderSizePixel = 0
	bar_bg.ZIndex = 83
	local bgc = Instance.new("UICorner")
	bgc.CornerRadius = UDim.new(0.5, 0)
	bgc.Parent = bar_bg
	bar_bg.Parent = ctrl

	local bar_fill = Instance.new("Frame")
	bar_fill.Size = UDim2.fromScale(0, 1)
	bar_fill.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	bar_fill.BorderSizePixel = 0
	bar_fill.ZIndex = 84
	local bfc = Instance.new("UICorner")
	bfc.CornerRadius = UDim.new(0.5, 0)
	bfc.Parent = bar_fill
	bar_fill.Parent = bar_bg
	self._bar_fill = bar_fill

	-- MVP Awards header & chips row
	local mvp_lbl = Instance.new("TextLabel")
	mvp_lbl.BackgroundTransparency = 1
	mvp_lbl.Size = UDim2.new(1, 0, 0, 16)
	mvp_lbl.FontFace = FONT_B
	mvp_lbl.TextSize = 11
	mvp_lbl.TextXAlignment = Enum.TextXAlignment.Left
	mvp_lbl.TextColor3 = Color3.fromRGB(250, 204, 21)
	mvp_lbl.Text = Locale.t("mvp_header")
	mvp_lbl.LayoutOrder = 4
	mvp_lbl.ZIndex = 82
	mvp_lbl.Parent = card

	local mvp_row = Instance.new("Frame")
	mvp_row.Name = "MvpRow"
	mvp_row.BackgroundTransparency = 1
	mvp_row.Size = UDim2.new(1, 0, 0, 56)
	mvp_row.LayoutOrder = 5
	mvp_row.ZIndex = 82
	local ml = Instance.new("UIListLayout")
	ml.FillDirection = Enum.FillDirection.Horizontal
	ml.Padding = UDim.new(0, 8)
	ml.Parent = mvp_row
	mvp_row.Parent = card
	self._mvp_row = mvp_row

	btn.MouseButton1Click:Connect(function()
		self:open()
	end)
	close.MouseButton1Click:Connect(function()
		self:close()
	end)
	dim.MouseButton1Click:Connect(function()
		self:close()
	end)
	play_btn.MouseButton1Click:Connect(function()
		self._playing = not self._playing
		play_btn.Text = if self._playing then Locale.t("timelapse_pause") else Locale.t("timelapse_play")
	end)
	spd_btn.MouseButton1Click:Connect(function()
		self._speed = if self._speed < 1.5 then 2.0 else 1.0
		spd_btn.Text = if self._speed > 1.5 then "2x" else "1x"
	end)

	return self
end

function TimelapseView._ensure_image(self: any): boolean
	if self._img ~= nil then
		return true
	end
	if not IS_ROBLOX or AssetService == nil then
		return false
	end
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(TW, TH) })
	end)
	if ok and img ~= nil then
		self._img = img
		if self._screen ~= nil then
			self._screen.ImageContent = Content.fromObject(img)
		end
		return true
	end
	return false
end

--- Called when GameOver opens: reveals the button if the match recorder captured >= 2 frames.
function TimelapseView.attach_from_world(self: any)
	local rec = if self.ctx ~= nil then self.ctx:world_call("get_timelapse", {}) else nil
	self._recorder = rec
	local ready = rec ~= nil and type(rec.frame_count) == "function" and rec:frame_count() >= 2
	if self._btn ~= nil then
		self._btn.Visible = ready
	end
end

function TimelapseView.hide_all(self: any)
	self:close()
	if self._btn ~= nil then
		self._btn.Visible = false
	end
end

function TimelapseView._rebuild_mvps(self: any)
	if self._mvp_row == nil then
		return
	end
	for _, ch in self._mvp_row:GetChildren() do
		if ch:IsA("Frame") then
			ch:Destroy()
		end
	end
	local rec = self._recorder
	local cards = if rec ~= nil and type(rec.compute_mvps) == "function" then rec:compute_mvps() else {}
	local n = math.max(1, math.min(4, #cards))
	for i = 1, math.min(4, #cards) do
		local c = cards[i]
		local chip = Instance.new("Frame")
		chip.Size = UDim2.new(1 / n, -6, 1, 0)
		chip.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		chip.BorderSizePixel = 0
		chip.ZIndex = 83
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 8)
		cc.Parent = chip
		local cs = Instance.new("UIStroke")
		cs.Thickness = 1.2
		cs.Color = c.color
		cs.Transparency = 0.25
		cs.Parent = chip
		chip.Parent = self._mvp_row

		local function lbl(text: string, y: number, sz: number, col: Color3, bold: boolean)
			local l = Instance.new("TextLabel")
			l.BackgroundTransparency = 1
			l.Position = UDim2.fromOffset(7, y)
			l.Size = UDim2.new(1, -14, 0, sz + 3)
			l.FontFace = if bold then FONT_B else FONT_M
			l.TextSize = sz
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.TextTruncate = Enum.TextTruncate.AtEnd
			l.TextColor3 = col
			l.Text = text
			l.ZIndex = 84
			l.Parent = chip
		end
		lbl(c.title, 4, 10, Color3.fromRGB(148, 163, 184), true)
		lbl(c.name, 19, 12, Color3.fromRGB(248, 250, 252), true)
		lbl(c.value, 36, 12, c.color, true)
	end
end

function TimelapseView.open(self: any)
	local rec = self._recorder
	if rec == nil or rec:frame_count() < 2 then
		return
	end
	self.is_open = true
	self._playing = true
	self._cursor = 1.0
	self._drawn_idx = -1
	if self._play_btn ~= nil then
		self._play_btn.Text = Locale.t("timelapse_pause")
	end
	self:_rebuild_mvps()
	if self._dim ~= nil then
		self._dim.Visible = true
	end
	self:_ensure_image()
	if RunService ~= nil and self._conn == nil then
		self._conn = RunService.RenderStepped:Connect(function(dt: number)
			self:_step(dt)
		end)
	end
end

function TimelapseView.close(self: any)
	self.is_open = false
	if self._dim ~= nil then
		self._dim.Visible = false
	end
	if self._conn ~= nil then
		self._conn:Disconnect()
		self._conn = nil
	end
end

function TimelapseView._step(self: any, dt: number)
	if not self.is_open or self._recorder == nil then
		return
	end
	local count = self._recorder:frame_count()
	if count < 2 then
		return
	end
	if self._playing then
		-- Replay entire match smoothly in ~7 seconds at 1x speed
		local fps = math.clamp(count / 7.0, 2.0, 24.0) * self._speed
		self._cursor += dt * fps
		if self._cursor > count + 0.99 then
			self._cursor = 1.0
		end
	end
	local idx = math.clamp(math.floor(self._cursor), 1, count)
	if idx ~= self._drawn_idx and self._img ~= nil then
		self._drawn_idx = idx
		if self._recorder:render_frame(idx, self._buf) then
			pcall(function()
				(self._img :: EditableImage):WritePixelsBuffer(Vector2.zero, Vector2.new(TW, TH), self._buf)
			end)
		end
	end
	if self._bar_fill ~= nil then
		self._bar_fill.Size = UDim2.fromScale((idx - 1) / math.max(1, count - 1), 1)
	end
end

function TimelapseView.destroy(self: any)
	self:close()
	if self._btn ~= nil then
		self._btn:Destroy()
	end
	if self._dim ~= nil then
		self._dim:Destroy()
	end
end

return TimelapseView
