--!nonstrict
-- Match Map Timelapse Player & MVP Awards Modal (ROADMAP.md).
--
-- Attached cleanly to GameOver: offers a sleek "▶ Timelapse & MVP" pill at top-right (clear of
-- GameOver's bottom action buttons). Opening it replays the full map evolution at 6–8 seconds on
-- a pixel-crisp 128 x 64 EditableImage with Play/Pause, 1x/2x speed, progress bar, and MVP cards.
-- Uses sibling dim + Active card and UIScale responsive fitting so it works on all landscape phones
-- and cleanly destroys its EditableImage when closed.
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
local DESIGN_W, DESIGN_H = 520, 444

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

	-- Non-intrusive launcher pill at top-right of GameOver (never collides with bottom Return button)
	local btn = Instance.new("TextButton")
	btn.Name = "TimelapseBtn"
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = UDim2.new(1, -18, 0, 18)
	btn.Size = UDim2.fromOffset(172, 36)
	btn.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.FontFace = FONT_B
	btn.TextSize = 13
	btn.TextColor3 = Color3.fromRGB(56, 189, 248)
	btn.Text = Locale.t("timelapse_btn")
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

	-- Wrapper holds dim and card as SIBLINGS so interior card clicks never bubble to dim
	local modal = Instance.new("Frame")
	modal.Name = "TimelapseModal"
	modal.BackgroundTransparency = 1
	modal.Size = UDim2.fromScale(1, 1)
	modal.Visible = false
	modal.ZIndex = 80
	modal.Parent = parent_gui
	self._modal = modal

	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.fromRGB(2, 6, 23)
	dim.BackgroundTransparency = 0.25
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.ZIndex = 80
	dim.Parent = modal
	self._dim = dim

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(DESIGN_W, 0)
	card.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	card.BackgroundTransparency = 0.03
	card.BorderSizePixel = 0
	card.Active = true
	card.ZIndex = 81
	local cscale = Instance.new("UIScale")
	cscale.Scale = 1
	cscale.Parent = card
	self._card_scale = cscale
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
	card.Parent = modal
	self._card = card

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

--- Fit button and modal cleanly into safe viewport area (prevents clipping on landscape phones).
function TimelapseView.apply_layout(self: any)
	local ctx = self.ctx
	if ctx == nil then
		return
	end
	local area = ctx:clear_rect()
	if self._btn ~= nil then
		local right_x = math.floor(area.Max.X - 12)
		local top_y = math.floor(area.Min.Y + 12)
		self._btn.Position = UDim2.fromOffset(right_x, top_y)
	end
	if self._card ~= nil and self._card_scale ~= nil then
		local sc = math.min((area.Width - 20) / DESIGN_W, (area.Height - 16) / DESIGN_H, 1.0)
		self._card_scale.Scale = math.max(0.55, sc)
		local cx = math.floor(area.Min.X + area.Width * 0.5)
		local cy = math.floor(area.Min.Y + area.Height * 0.5)
		self._card.Position = UDim2.fromOffset(cx, cy)
	end
end

function TimelapseView._ensure_image(self: any): boolean
	if self._img ~= nil then
		return true
	end
	if AssetService == nil or self._screen == nil then
		return false
	end
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(TW, TH) })
	end)
	if not ok or img == nil then
		return false
	end
	self._img = img
	pcall(function()
		self._screen.ImageContent = Content.fromObject(img)
	end)
	return true
end

function TimelapseView._release_image(self: any)
	if self._screen ~= nil then
		pcall(function()
			self._screen.ImageContent = Content.none
		end)
	end
	if self._img ~= nil then
		pcall(function()
			(self._img :: EditableImage):Destroy()
		end)
		self._img = nil
	end
end

function TimelapseView._rebuild_mvps(self: any)
	if self._mvp_row == nil or self._recorder == nil then
		return
	end
	for _, ch in self._mvp_row:GetChildren() do
		if ch:IsA("Frame") then
			ch:Destroy()
		end
	end
	local mvps = self._recorder:compute_mvps()
	if #mvps == 0 then
		return
	end
	local n = #mvps
	local w = math.floor((488 - (n - 1) * 8) / n)
	for idx, m in ipairs(mvps) do
		local card = Instance.new("Frame")
		card.Name = "Mvp_" .. tostring(idx)
		card.Size = UDim2.fromOffset(w, 54)
		card.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		card.BorderSizePixel = 0
		card.LayoutOrder = idx
		card.ZIndex = 83
		local cc = Instance.new("UICorner")
		cc.CornerRadius = UDim.new(0, 8)
		cc.Parent = card
		local cs = Instance.new("UIStroke")
		cs.Thickness = 1.1
		cs.Color = Color3.fromRGB(250, 204, 21)
		cs.Transparency = 0.5
		cs.Parent = card

		local l1 = Instance.new("TextLabel")
		l1.BackgroundTransparency = 1
		l1.Position = UDim2.fromOffset(6, 4)
		l1.Size = UDim2.new(1, -12, 0, 14)
		l1.FontFace = FONT_B
		l1.TextSize = 10
		l1.TextXAlignment = Enum.TextXAlignment.Left
		l1.TextColor3 = Color3.fromRGB(250, 204, 21)
		l1.TextTruncate = Enum.TextTruncate.AtEnd
		l1.Text = Locale.t(m.title_key)
		l1.ZIndex = 84
		l1.Parent = card

		local l2 = Instance.new("TextLabel")
		l2.BackgroundTransparency = 1
		l2.Position = UDim2.fromOffset(6, 19)
		l2.Size = UDim2.new(1, -12, 0, 16)
		l2.FontFace = FONT_B
		l2.TextSize = 12
		l2.TextXAlignment = Enum.TextXAlignment.Left
		l2.TextColor3 = Color3.fromRGB(248, 250, 252)
		l2.TextTruncate = Enum.TextTruncate.AtEnd
		l2.Text = tostring(m.name)
		l2.ZIndex = 84
		l2.Parent = card

		local l3 = Instance.new("TextLabel")
		l3.BackgroundTransparency = 1
		l3.Position = UDim2.fromOffset(6, 36)
		l3.Size = UDim2.new(1, -12, 0, 14)
		l3.FontFace = FONT_M
		l3.TextSize = 10
		l3.TextXAlignment = Enum.TextXAlignment.Left
		l3.TextColor3 = Color3.fromRGB(148, 163, 184)
		l3.Text = tostring(m.detail)
		l3.ZIndex = 84
		l3.Parent = card

		card.Parent = self._mvp_row
	end
end

--- Pull the live MapTimelapse recorder from WorldView (called when GameOver opens).
function TimelapseView.attach_from_world(self: any)
	local rec = if self.ctx ~= nil then self.ctx:world_call("get_timelapse", {}) else nil
	self:set_recorder(rec)
end

--- Attach the match's MapTimelapse recorder and reveal the launcher pill if frames were recorded.
function TimelapseView.set_recorder(self: any, recorder: any)
	self._recorder = recorder
	local ready = recorder ~= nil and type(recorder.frame_count) == "function" and recorder:frame_count() >= 2
	if self._btn ~= nil then
		self._btn.Visible = ready
		if ready then
			self:apply_layout()
		end
	end
	if not ready then
		self:close()
	end
end

function TimelapseView.hide_all(self: any)
	self:close()
	if self._btn ~= nil then
		self._btn.Visible = false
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
	self:apply_layout()
	if self._modal ~= nil then
		self._modal.Visible = true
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
	if self._modal ~= nil then
		self._modal.Visible = false
	end
	if self._conn ~= nil then
		self._conn:Disconnect()
		self._conn = nil
	end
	self:_release_image()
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
	if self._modal ~= nil then
		self._modal:Destroy()
	end
end

return TimelapseView
