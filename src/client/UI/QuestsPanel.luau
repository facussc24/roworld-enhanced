--!nonstrict
-- Daily Quests & 7-Day Login Streak Modal + Compact Launcher (ROADMAP.md — D1/D7 Retention + Fair Play).
--
-- Displays:
--   1. Compact 7-Day Login Streak strip (Days 1-6 Stars, Day 7 +50 Crate Shards) with one-click Claim.
--   2. 3 UTC Daily Missions with progress bars, Stars + Crate Shards rewards, and Claim buttons.
-- Uses sibling dim + Active card (interior clicks never close the modal), responsive UIScale fitted
-- to ctx:clear_rect() for landscape phones, and left-edge launcher placement clear of CrateButton
-- and Leaderboard. Auto-localizes ES / EN via Locale.
local IS_ROBLOX = typeof(game) == "Instance"
local DailyQuests: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.DailyQuests)
	else (require :: any)("../../shared/Data/DailyQuests")
local DailyStreak: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.DailyStreak)
	else (require :: any)("../../shared/Data/DailyStreak")
local Locale: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else (require :: any)("../../shared/Data/Locale")

local QuestsPanel = {}
QuestsPanel.__index = QuestsPanel

local FONT_B = Font.fromId(12187365977, Enum.FontWeight.Bold)
local FONT_M = Font.fromId(12187365977, Enum.FontWeight.Medium)
local DESIGN_W, DESIGN_H = 420, 344

function QuestsPanel.new(ctx: any, parent_gui: Instance?)
	local self = setmetatable({}, QuestsPanel) :: any
	self.ctx = ctx
	self.is_open = false
	self.visible = false
	self.on_toggle = nil :: ((boolean) -> ())?
	self._rows = {} :: { any }
	self._streak_tiles = {} :: { any }

	if not IS_ROBLOX or parent_gui == nil then
		return self
	end

	-- Compact launcher button anchored LEFT edge (clear of top-right CrateButton & Leaderboard)
	local btn = Instance.new("TextButton")
	btn.Name = "DailyQuestsBtn"
	btn.AnchorPoint = Vector2.new(0, 0)
	btn.Position = UDim2.new(0, 14, 0, 14)
	btn.Size = UDim2.fromOffset(124, 30)
	btn.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	btn.BackgroundTransparency = 0.12
	btn.BorderSizePixel = 0
	btn.FontFace = FONT_B
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(250, 204, 21)
	btn.Text = Locale.t("quests_btn")
	btn.ZIndex = 20
	btn.Visible = false
	local bc = Instance.new("UICorner")
	bc.CornerRadius = UDim.new(0, 9)
	bc.Parent = btn
	local bs = Instance.new("UIStroke")
	bs.Thickness = 1.4
	bs.Color = Color3.fromRGB(250, 204, 21)
	bs.Transparency = 0.4
	bs.Parent = btn
	btn.Parent = parent_gui
	self._btn = btn
	self._btn_stroke = bs

	-- Wrapper holds dim & card as SIBLINGS so interior card clicks never bubble to dim
	local modal = Instance.new("Frame")
	modal.Name = "DailyQuestsModal"
	modal.BackgroundTransparency = 1
	modal.Size = UDim2.fromScale(1, 1)
	modal.ZIndex = 70
	modal.Visible = false
	modal.Parent = parent_gui
	self._modal = modal

	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.fromRGB(3, 7, 18)
	dim.BackgroundTransparency = 0.35
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.ZIndex = 70
	dim.Parent = modal
	self._dim = dim

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(DESIGN_W, 0)
	card.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.Active = true
	card.ZIndex = 71
	local cscale = Instance.new("UIScale")
	cscale.Scale = 1
	cscale.Parent = card
	self._card_scale = cscale
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 14)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Thickness = 1.6
	cs.Color = Color3.fromRGB(250, 204, 21)
	cs.Transparency = 0.35
	cs.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 14)
	pad.PaddingRight = UDim.new(0, 14)
	pad.PaddingTop = UDim.new(0, 12)
	pad.PaddingBottom = UDim.new(0, 12)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card
	card.Parent = modal
	self._card = card

	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 34)
	head.LayoutOrder = 1
	head.ZIndex = 72
	head.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(0, 0)
	title.Size = UDim2.new(1, -36, 0, 18)
	title.FontFace = FONT_B
	title.TextSize = 15
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(250, 204, 21)
	title.Text = Locale.t("quests_title")
	title.ZIndex = 72
	title.Parent = head

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 18)
	sub.Size = UDim2.new(1, -36, 0, 15)
	sub.FontFace = FONT_M
	sub.TextSize = 10
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(148, 163, 184)
	sub.Text = Locale.t("quests_sub")
	sub.ZIndex = 72
	sub.Parent = head

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, 0)
	close.Size = UDim2.fromOffset(28, 28)
	close.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	close.BorderSizePixel = 0
	close.FontFace = FONT_B
	close.TextSize = 13
	close.TextColor3 = Color3.fromRGB(226, 232, 240)
	close.Text = "✕"
	close.ZIndex = 73
	local clc = Instance.new("UICorner")
	clc.CornerRadius = UDim.new(0, 8)
	clc.Parent = close
	close.Parent = head

	-- 7-Day Daily Login Streak Strip (LayoutOrder = 2, above the 3 Daily Quests)
	local streak_box = Instance.new("Frame")
	streak_box.Name = "StreakBox"
	streak_box.Size = UDim2.new(1, 0, 0, 76)
	streak_box.BackgroundColor3 = Color3.fromRGB(20, 31, 49)
	streak_box.BorderSizePixel = 0
	streak_box.LayoutOrder = 2
	streak_box.ZIndex = 72
	local sbc = Instance.new("UICorner")
	sbc.CornerRadius = UDim.new(0, 10)
	sbc.Parent = streak_box
	local sbs = Instance.new("UIStroke")
	sbs.Thickness = 1.2
	sbs.Color = Color3.fromRGB(56, 189, 248)
	sbs.Transparency = 0.45
	sbs.Parent = streak_box
	streak_box.Parent = card
	self._streak_stroke = sbs

	local st_title = Instance.new("TextLabel")
	st_title.BackgroundTransparency = 1
	st_title.Position = UDim2.fromOffset(10, 5)
	st_title.Size = UDim2.new(1, -124, 0, 18)
	st_title.FontFace = FONT_B
	st_title.TextSize = 11
	st_title.TextXAlignment = Enum.TextXAlignment.Left
	st_title.TextColor3 = Color3.fromRGB(125, 211, 252)
	st_title.Text = Locale.t("streak_title")
	st_title.ZIndex = 73
	st_title.Parent = streak_box

	local st_btn = Instance.new("TextButton")
	st_btn.Name = "ClaimStreak"
	st_btn.AnchorPoint = Vector2.new(1, 0)
	st_btn.Position = UDim2.new(1, -8, 0, 4)
	st_btn.Size = UDim2.fromOffset(110, 22)
	st_btn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	st_btn.BorderSizePixel = 0
	st_btn.FontFace = FONT_B
	st_btn.TextSize = 11
	st_btn.TextColor3 = Color3.fromRGB(6, 20, 14)
	st_btn.Text = Locale.t("streak_claim_btn", 1)
	st_btn.ZIndex = 74
	local stbc = Instance.new("UICorner")
	stbc.CornerRadius = UDim.new(0, 6)
	stbc.Parent = st_btn
	st_btn.Parent = streak_box
	self._streak_btn = st_btn

	st_btn.MouseButton1Click:Connect(function()
		local sess = self.ctx and self.ctx.session
		if sess ~= nil and type(sess.claim_streak) == "function" then
			sess:claim_streak()
		end
	end)

	local days_row = Instance.new("Frame")
	days_row.Name = "Days"
	days_row.BackgroundTransparency = 1
	days_row.Position = UDim2.fromOffset(8, 29)
	days_row.Size = UDim2.new(1, -16, 0, 40)
	days_row.ZIndex = 73
	local dl = Instance.new("UIListLayout")
	dl.FillDirection = Enum.FillDirection.Horizontal
	dl.Padding = UDim.new(0, 4)
	dl.SortOrder = Enum.SortOrder.LayoutOrder
	dl.HorizontalAlignment = Enum.HorizontalAlignment.Center
	dl.Parent = days_row
	days_row.Parent = streak_box

	for d = 1, DailyStreak.DAYS do
		local rew = DailyStreak.REWARDS[d]
		local tile = Instance.new("Frame")
		tile.Name = "Day" .. tostring(d)
		tile.Size = UDim2.fromOffset(50, 40)
		tile.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
		tile.BorderSizePixel = 0
		tile.LayoutOrder = d
		tile.ZIndex = 73
		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 7)
		tc.Parent = tile
		local ts = Instance.new("UIStroke")
		ts.Thickness = 1.2
		ts.Color = Color3.fromRGB(71, 85, 105)
		ts.Transparency = 0.45
		ts.Parent = tile

		local d_lbl = Instance.new("TextLabel")
		d_lbl.BackgroundTransparency = 1
		d_lbl.Position = UDim2.fromOffset(0, 3)
		d_lbl.Size = UDim2.new(1, 0, 0, 14)
		d_lbl.FontFace = FONT_B
		d_lbl.TextSize = 10
		d_lbl.TextColor3 = Color3.fromRGB(148, 163, 184)
		d_lbl.Text = Locale.t("streak_day_prefix", d)
		d_lbl.ZIndex = 74
		d_lbl.Parent = tile

		local r_lbl = Instance.new("TextLabel")
		r_lbl.BackgroundTransparency = 1
		r_lbl.Position = UDim2.fromOffset(0, 18)
		r_lbl.Size = UDim2.new(1, 0, 0, 18)
		r_lbl.FontFace = FONT_B
		r_lbl.TextSize = 10
		r_lbl.TextColor3 = if d == DailyStreak.DAYS
			then Color3.fromRGB(56, 189, 248)
			else Color3.fromRGB(250, 204, 21)
		r_lbl.Text = rew.short
		r_lbl.ZIndex = 74
		r_lbl.Parent = tile

		tile.Parent = days_row
		self._streak_tiles[d] = { frame = tile, stroke = ts, day_lbl = d_lbl, rew_lbl = r_lbl, short = rew.short }
	end

	local rows_box = Instance.new("Frame")
	rows_box.Name = "Rows"
	rows_box.BackgroundTransparency = 1
	rows_box.AutomaticSize = Enum.AutomaticSize.Y
	rows_box.Size = UDim2.new(1, 0, 0, 0)
	rows_box.LayoutOrder = 3
	rows_box.ZIndex = 72
	local rl = Instance.new("UIListLayout")
	rl.Padding = UDim.new(0, 6)
	rl.SortOrder = Enum.SortOrder.LayoutOrder
	rl.Parent = rows_box
	rows_box.Parent = card
	self._rows_box = rows_box

	btn.MouseButton1Click:Connect(function()
		self:set_open(not self.is_open)
	end)
	close.MouseButton1Click:Connect(function()
		self:set_open(false)
	end)
	dim.MouseButton1Click:Connect(function()
		self:set_open(false)
	end)

	self:refresh()
	return self
end

--- Position launcher button clear of top-left safe insets & TopBar, and scale modal for phones.
function QuestsPanel.apply_layout(self: any)
	local ctx = self.ctx
	if ctx == nil then
		return
	end
	local area = ctx:clear_rect()
	if self._btn ~= nil then
		local left_x = math.floor(math.max(12, area.Min.X + 10))
		local res_y = if ctx.reserved_top_left ~= nil then ctx.reserved_top_left.Max.Y else 0
		local top_y = math.floor(math.max(area.Min.Y + 8, res_y + 8))
		self._btn.Position = UDim2.fromOffset(left_x, top_y)
	end
	if self._card ~= nil and self._card_scale ~= nil then
		local sc = math.min((area.Width - 20) / DESIGN_W, (area.Height - 16) / DESIGN_H, 1.0)
		self._card_scale.Scale = math.max(0.62, sc)
		local cx = math.floor(area.Min.X + area.Width * 0.5)
		local cy = math.floor(area.Min.Y + area.Height * 0.5)
		self._card.Position = UDim2.fromOffset(cx, cy)
	end
end

function QuestsPanel.set_visible(self: any, on: boolean)
	self.visible = on
	if self._btn ~= nil then
		self._btn.Visible = on
		if on then
			self:apply_layout()
		end
	end
	if not on and self.is_open then
		self:set_open(false)
	end
end

function QuestsPanel.set_open(self: any, on: boolean)
	if self.is_open == on then
		return
	end
	self.is_open = on
	if self._modal ~= nil then
		self._modal.Visible = on
	end
	if on then
		self:refresh()
		self:apply_layout()
	end
	if type(self.on_toggle) == "function" then
		pcall(self.on_toggle, on)
	end
end

function QuestsPanel._refresh_streak(self: any, s: any): number
	local st = if s ~= nil and type(s.streak) == "table" then s.streak else DailyStreak.status(0, 0)
	local can_claim = st.can_claim == true
	local claimed_day = math.clamp(tonumber(st.streak_day) or 0, 0, DailyStreak.DAYS)
	local next_day = math.clamp(tonumber(st.next_day) or 1, 1, DailyStreak.DAYS)

	if self._streak_btn ~= nil then
		if can_claim then
			self._streak_btn.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
			self._streak_btn.TextColor3 = Color3.fromRGB(6, 20, 14)
			self._streak_btn.Text = Locale.t("streak_claim_btn", next_day)
			self._streak_btn.Active = true
		else
			self._streak_btn.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
			self._streak_btn.TextColor3 = Color3.fromRGB(148, 163, 184)
			self._streak_btn.Text = Locale.t("streak_claimed_today")
			self._streak_btn.Active = false
		end
	end
	if self._streak_stroke ~= nil then
		self._streak_stroke.Color = if can_claim then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(56, 189, 248)
		self._streak_stroke.Transparency = if can_claim then 0.1 else 0.5
	end

	for d = 1, DailyStreak.DAYS do
		local t = self._streak_tiles[d]
		if t == nil then
			continue
		end
		local is_done = d <= claimed_day
		local is_today = can_claim and d == next_day
		if is_done then
			t.frame.BackgroundColor3 = Color3.fromRGB(19, 44, 34)
			t.stroke.Color = Color3.fromRGB(34, 197, 94)
			t.stroke.Transparency = 0.25
			t.day_lbl.Text = "✓ " .. Locale.t("streak_day_prefix", d)
			t.day_lbl.TextColor3 = Color3.fromRGB(134, 239, 172)
			t.rew_lbl.Text = t.short
			t.rew_lbl.TextColor3 = Color3.fromRGB(187, 247, 208)
		elseif is_today then
			t.frame.BackgroundColor3 = Color3.fromRGB(30, 58, 92)
			t.stroke.Color = Color3.fromRGB(250, 204, 21)
			t.stroke.Transparency = 0.05
			t.day_lbl.Text = Locale.t("streak_day_prefix", d)
			t.day_lbl.TextColor3 = Color3.fromRGB(254, 240, 138)
			t.rew_lbl.Text = t.short
			t.rew_lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
		else
			t.frame.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
			t.stroke.Color = if d == DailyStreak.DAYS
				then Color3.fromRGB(56, 189, 248)
				else Color3.fromRGB(71, 85, 105)
			t.stroke.Transparency = if d == DailyStreak.DAYS then 0.35 else 0.55
			t.day_lbl.Text = Locale.t("streak_day_prefix", d)
			t.day_lbl.TextColor3 = Color3.fromRGB(148, 163, 184)
			t.rew_lbl.Text = t.short
			t.rew_lbl.TextColor3 = if d == DailyStreak.DAYS
				then Color3.fromRGB(56, 189, 248)
				else Color3.fromRGB(250, 204, 21)
		end
	end

	return if can_claim then 1 else 0
end

function QuestsPanel.refresh(self: any)
	if self._rows_box == nil then
		return
	end
	local s = self.ctx and self.ctx.session
	local ready_count = self:_refresh_streak(s)

	local data = if s ~= nil and type(s.quests) == "table" then s.quests else nil
	local list: { any } = if data ~= nil and type(data.quests) == "table" then data.quests else {}
	if #list == 0 then
		-- Fallback preview before server reply arrives
		for _, q in DailyQuests.today() do
			table.insert(list, {
				id = q.id,
				metric = q.metric,
				locale_key = q.locale_key,
				goal = q.goal,
				progress = 0,
				claimed = false,
				stars = q.stars,
				merit = q.merit,
			})
		end
	end

	for _, child in self._rows_box:GetChildren() do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end

	for idx, q in ipairs(list) do
		local done = (q.progress or 0) >= (q.goal or 1)
		local can_claim = done and not q.claimed
		if can_claim then
			ready_count += 1
		end

		local row = Instance.new("Frame")
		row.Name = "Quest_" .. tostring(q.id)
		row.Size = UDim2.new(1, 0, 0, 56)
		row.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
		row.BorderSizePixel = 0
		row.LayoutOrder = idx
		row.ZIndex = 72
		local rc = Instance.new("UICorner")
		rc.CornerRadius = UDim.new(0, 10)
		rc.Parent = row
		local rs = Instance.new("UIStroke")
		rs.Thickness = 1.2
		rs.Color = if can_claim then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(71, 85, 105)
		rs.Transparency = if can_claim then 0.1 else 0.5
		rs.Parent = row
		row.Parent = self._rows_box

		local qtitle = Instance.new("TextLabel")
		qtitle.BackgroundTransparency = 1
		qtitle.Position = UDim2.fromOffset(10, 5)
		qtitle.Size = UDim2.new(1, -110, 0, 17)
		qtitle.FontFace = FONT_B
		qtitle.TextSize = 12
		qtitle.TextXAlignment = Enum.TextXAlignment.Left
		qtitle.TextColor3 = Color3.fromRGB(248, 250, 252)
		qtitle.Text = Locale.t(q.locale_key or q.id, q.goal or 1)
		qtitle.ZIndex = 73
		qtitle.Parent = row

		local rew = Instance.new("TextLabel")
		rew.BackgroundTransparency = 1
		rew.Position = UDim2.fromOffset(10, 22)
		rew.Size = UDim2.new(1, -110, 0, 14)
		rew.FontFace = FONT_M
		rew.TextSize = 10
		rew.TextXAlignment = Enum.TextXAlignment.Left
		rew.TextColor3 = Color3.fromRGB(250, 204, 21)
		rew.Text = Locale.t("quests_reward", q.stars or 0, q.merit or 0)
		rew.ZIndex = 73
		rew.Parent = row

		-- Progress bar
		local bar_bg = Instance.new("Frame")
		bar_bg.Position = UDim2.fromOffset(10, 40)
		bar_bg.Size = UDim2.new(1, -112, 0, 7)
		bar_bg.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
		bar_bg.BorderSizePixel = 0
		bar_bg.ZIndex = 73
		local bbc = Instance.new("UICorner")
		bbc.CornerRadius = UDim.new(0.5, 0)
		bbc.Parent = bar_bg
		bar_bg.Parent = row

		local frac = math.clamp((q.progress or 0) / math.max(1, q.goal or 1), 0, 1)
		local bar_fill = Instance.new("Frame")
		bar_fill.Size = UDim2.fromScale(frac, 1)
		bar_fill.BackgroundColor3 = if done then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(56, 189, 248)
		bar_fill.BorderSizePixel = 0
		bar_fill.ZIndex = 74
		local bfc = Instance.new("UICorner")
		bfc.CornerRadius = UDim.new(0.5, 0)
		bfc.Parent = bar_fill
		bar_fill.Parent = bar_bg

		-- Claim / status button
		local act = Instance.new("TextButton")
		act.AnchorPoint = Vector2.new(1, 0.5)
		act.Position = UDim2.new(1, -10, 0.5, 0)
		act.Size = UDim2.fromOffset(88, 32)
		act.BorderSizePixel = 0
		act.FontFace = FONT_B
		act.TextSize = 12
		act.ZIndex = 74
		local ac = Instance.new("UICorner")
		ac.CornerRadius = UDim.new(0, 8)
		ac.Parent = act
		if can_claim then
			act.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
			act.TextColor3 = Color3.fromRGB(6, 20, 14)
			act.Text = Locale.t("quests_claim")
			act.Active = true
			act.MouseButton1Click:Connect(function()
				if s ~= nil and type(s.claim_quest) == "function" then
					s:claim_quest(q.id)
				end
			end)
		elseif q.claimed then
			act.BackgroundColor3 = Color3.fromRGB(51, 65, 85)
			act.TextColor3 = Color3.fromRGB(148, 163, 184)
			act.Text = "✓ " .. Locale.t("quests_claimed")
			act.Active = false
		else
			act.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
			act.TextColor3 = Color3.fromRGB(203, 213, 225)
			act.Text = string.format("%d / %d", q.progress or 0, q.goal or 1)
			act.Active = false
		end
		act.Parent = row
	end

	if self._btn ~= nil then
		self._btn.Text = if ready_count > 0 then Locale.t("quests_btn_ready", ready_count) else Locale.t("quests_btn")
		self._btn_stroke.Color = if ready_count > 0 then Color3.fromRGB(34, 197, 94) else Color3.fromRGB(250, 204, 21)
	end
end

function QuestsPanel.destroy(self: any)
	if self._btn ~= nil then
		self._btn:Destroy()
	end
	if self._modal ~= nil then
		self._modal:Destroy()
	end
end

return QuestsPanel
