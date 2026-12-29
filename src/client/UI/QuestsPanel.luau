--!nonstrict
-- Daily Quests Modal & Compact Launcher (ROADMAP.md — D1/D7 Retention + Fair Play).
--
-- Displays the 3 UTC daily missions with clean progress bars, Stars + Merit Points rewards, and
-- one-click Claim buttons. Auto-localizes Spanish / English via Data/Locale.
local IS_ROBLOX = typeof(game) == "Instance"
local DailyQuests: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.DailyQuests)
	else (require :: any)("../../shared/Data/DailyQuests")
local Locale: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else (require :: any)("../../shared/Data/Locale")

local QuestsPanel = {}
QuestsPanel.__index = QuestsPanel

local FONT_B = Font.fromId(12187365977, Enum.FontWeight.Bold)
local FONT_M = Font.fromId(12187365977, Enum.FontWeight.Medium)

function QuestsPanel.new(ctx: any, parent_gui: Instance?)
	local self = setmetatable({}, QuestsPanel) :: any
	self.ctx = ctx
	self.is_open = false
	self.visible = false
	self._rows = {} :: { any }

	if not IS_ROBLOX or parent_gui == nil then
		return self
	end

	-- Compact launcher button (bottom-left/top-left unobtrusive badge, shown on title & play)
	local btn = Instance.new("TextButton")
	btn.Name = "DailyQuestsBtn"
	btn.AnchorPoint = Vector2.new(1, 0)
	btn.Position = UDim2.new(1, -14, 0, 62)
	btn.Size = UDim2.fromOffset(118, 32)
	btn.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	btn.BackgroundTransparency = 0.12
	btn.BorderSizePixel = 0
	btn.FontFace = FONT_B
	btn.TextSize = 12
	btn.TextColor3 = Color3.fromRGB(250, 204, 21)
	btn.Text = Locale.t("quests_btn")
	btn.ZIndex = 41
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

	-- Centered Glass Modal
	local dim = Instance.new("TextButton")
	dim.Name = "DailyQuestsModal"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BackgroundColor3 = Color3.fromRGB(3, 7, 18)
	dim.BackgroundTransparency = 0.35
	dim.BorderSizePixel = 0
	dim.Size = UDim2.fromScale(1, 1)
	dim.ZIndex = 70
	dim.Visible = false
	dim.Parent = parent_gui
	self._dim = dim

	local card = Instance.new("Frame")
	card.Name = "Card"
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.fromScale(0.5, 0.5)
	card.AutomaticSize = Enum.AutomaticSize.Y
	card.Size = UDim2.fromOffset(410, 0)
	card.BackgroundColor3 = Color3.fromRGB(15, 23, 36)
	card.BackgroundTransparency = 0.04
	card.BorderSizePixel = 0
	card.ZIndex = 71
	local cc = Instance.new("UICorner")
	cc.CornerRadius = UDim.new(0, 14)
	cc.Parent = card
	local cs = Instance.new("UIStroke")
	cs.Thickness = 1.6
	cs.Color = Color3.fromRGB(250, 204, 21)
	cs.Transparency = 0.35
	cs.Parent = card
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 16)
	pad.PaddingRight = UDim.new(0, 16)
	pad.PaddingTop = UDim.new(0, 14)
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = card
	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 10)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = card
	card.Parent = dim
	self._card = card

	local head = Instance.new("Frame")
	head.BackgroundTransparency = 1
	head.Size = UDim2.new(1, 0, 0, 36)
	head.LayoutOrder = 1
	head.ZIndex = 72
	head.Parent = card

	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(0, 0)
	title.Size = UDim2.new(1, -36, 0, 20)
	title.FontFace = FONT_B
	title.TextSize = 16
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(250, 204, 21)
	title.Text = Locale.t("quests_title")
	title.ZIndex = 72
	title.Parent = head

	local sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Position = UDim2.fromOffset(0, 20)
	sub.Size = UDim2.new(1, -36, 0, 16)
	sub.FontFace = FONT_M
	sub.TextSize = 11
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(148, 163, 184)
	sub.Text = Locale.t("quests_sub")
	sub.ZIndex = 72
	sub.Parent = head

	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, 0, 0, 0)
	close.Size = UDim2.fromOffset(30, 30)
	close.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
	close.BorderSizePixel = 0
	close.FontFace = FONT_B
	close.TextSize = 14
	close.TextColor3 = Color3.fromRGB(226, 232, 240)
	close.Text = "✕"
	close.ZIndex = 73
	local clc = Instance.new("UICorner")
	clc.CornerRadius = UDim.new(0, 8)
	clc.Parent = close
	close.Parent = head

	local rows_box = Instance.new("Frame")
	rows_box.Name = "Rows"
	rows_box.BackgroundTransparency = 1
	rows_box.AutomaticSize = Enum.AutomaticSize.Y
	rows_box.Size = UDim2.new(1, 0, 0, 0)
	rows_box.LayoutOrder = 2
	rows_box.ZIndex = 72
	local rl = Instance.new("UIListLayout")
	rl.Padding = UDim.new(0, 8)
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

function QuestsPanel.set_visible(self: any, on: boolean)
	self.visible = on
	if self._btn ~= nil then
		self._btn.Visible = on
	end
	if not on then
		self:set_open(false)
	end
end

function QuestsPanel.set_open(self: any, on: boolean)
	self.is_open = on
	if self._dim ~= nil then
		self._dim.Visible = on
	end
	if on then
		self:refresh()
	end
end

function QuestsPanel.refresh(self: any)
	if self._rows_box == nil then
		return
	end
	local s = self.ctx and self.ctx.session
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

	local ready_count = 0
	for idx, q in ipairs(list) do
		local done = (q.progress or 0) >= (q.goal or 1)
		local can_claim = done and not q.claimed
		if can_claim then
			ready_count += 1
		end

		local row = Instance.new("Frame")
		row.Name = "Quest_" .. tostring(q.id)
		row.Size = UDim2.new(1, 0, 0, 62)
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
		qtitle.Position = UDim2.fromOffset(10, 6)
		qtitle.Size = UDim2.new(1, -110, 0, 18)
		qtitle.FontFace = FONT_B
		qtitle.TextSize = 13
		qtitle.TextXAlignment = Enum.TextXAlignment.Left
		qtitle.TextColor3 = Color3.fromRGB(248, 250, 252)
		qtitle.Text = Locale.t(q.locale_key or q.id, q.goal or 1)
		qtitle.ZIndex = 73
		qtitle.Parent = row

		local rew = Instance.new("TextLabel")
		rew.BackgroundTransparency = 1
		rew.Position = UDim2.fromOffset(10, 24)
		rew.Size = UDim2.new(1, -110, 0, 15)
		rew.FontFace = FONT_M
		rew.TextSize = 11
		rew.TextXAlignment = Enum.TextXAlignment.Left
		rew.TextColor3 = Color3.fromRGB(250, 204, 21)
		rew.Text = Locale.t("quests_reward", q.stars or 0, q.merit or 0)
		rew.ZIndex = 73
		rew.Parent = row

		-- Progress bar
		local bar_bg = Instance.new("Frame")
		bar_bg.Position = UDim2.fromOffset(10, 44)
		bar_bg.Size = UDim2.new(1, -112, 0, 8)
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
		act.Size = UDim2.fromOffset(88, 34)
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
	if self._dim ~= nil then
		self._dim:Destroy()
	end
end

return QuestsPanel
