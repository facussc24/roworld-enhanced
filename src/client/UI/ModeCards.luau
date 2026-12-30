--!nonstrict
-- CAMBIO PROPIO: tres opciones. Las dos online muestran sus salas antes de entrar.
--   ModeCards.new(ctx, on_play(mode_id)) -> { node, layout(w, compact) }
local TweenService = game:GetService("TweenService")
local W = require("./Widgets")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local GameModes = UICtx.data("GameModes")
local CompetitiveRanks = UICtx.data("CompetitiveRanks")

local ModeCards = {}
ModeCards.__index = ModeCards

local LOOK = {
	classic = { col = Paint.TEAL, icon = "globe", tag = "PLAY", line = "Map and difficulty of your choice", short = "Play vs bots" },
	multiplayer = { col = Color3.fromRGB(44, 99, 183), icon = "users", tag = "ONLINE", line = "Free-for-all or teams", short = "FFA or teams" },
	competitive = { col = Color3.fromRGB(184, 56, 72), icon = "crown", tag = "ONLINE", line = "World · Super buildings", short = "World · Supers" },
}

function ModeCards.new(ctx: any, on_play: (string) -> ())
	local self = setmetatable({}, ModeCards)
	self.ctx, self.on_play = ctx, on_play
	self.node = W.Control.new()
	self.node:set_mouse_filter(W.MOUSE_IGNORE)
	self.canvas = UICtx.canvas(self.node.gui, "Modes")
	self.cards = {}
	self._tags, self._labels = {}, {}
	return self
end

--- Casillas claras y oscuras sobre el color del modo: siempre las mismas para cada uno.
local function mosaic(parent: Instance, w: number, h: number, seed: number)
	local s = 13
	local rng = Random.new(seed)
	for y = 0, math.ceil(h / s) - 1 do
		for x = 0, math.ceil(w / s) - 1 do
			local r = rng:NextNumber()
			-- (mas llenas hacia la derecha, donde esta el dibujo)
			if r < 0.12 + 0.5 * (x * s / w) then
				local f = Paint.box(parent, x * s, y * s, s - 1, s - 1, if r < 0.2 then Color3.new(0, 0, 0) else Color3.new(1, 1, 1), 2, if r < 0.2 then 0.1 else 0.13)
				f.ZIndex = 3
			end
		end
	end
end

function ModeCards.layout(self, w: number, compact: boolean)
	local key = string.format("%d %s %.2f", w, tostring(compact), UITheme.scale)
	if key == self._key then
		return
	end
	self._key = key
	Paint.fit(self.canvas)
	for _, c in self.cards do
		c:Destroy()
	end
	table.clear(self.cards)
	local n = #GameModes.MENU
	local gap = if compact then 8 else 12
	local cw = math.floor((w - gap * (n - 1)) / n)
	local h = if compact then 78 else 132
	self.node:set_min_size(Vector2.new(w, h + 6))
	for i, m in GameModes.MENU do
		local look = LOOK[m.id] or LOOK.classic
		local x = (i - 1) * (cw + gap)
		local b = UICtx.make("TextButton", {
			Name = "Mode_" .. m.id,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = look.col,
			BorderSizePixel = 0,
			ClipsDescendants = false,
			Position = UDim2.fromOffset(x, 3),
			Size = UDim2.fromOffset(cw, h),
			ZIndex = 2,
		}, self.canvas)
		Paint.corner(b, 14)
		local art = UICtx.make("Frame", {
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Size = UDim2.new(1, -10, 1, -10),
			Position = UDim2.fromOffset(5, 5),
			ZIndex = 3,
		}, b)
		mosaic(art, cw - 10, h - 10, 40 + i)
		local px = if cw < 118 then 0 elseif compact then 28 else 54
		local ic = Paint.icon(b, look.icon, cw - px - (if compact then 9 else 14), if compact then 8 else 12, px, Color3.new(1, 1, 1))
		ic.ZIndex = 4
		ic.Visible = px > 0
		local is_comp_wide = m.id == "competitive" and not compact
		local name = Paint.text(b, string.upper(m.name), if compact then 10 else 16, h - (if compact then 40 elseif is_comp_wide then 76 else 62), cw - (if compact then 14 else 26), if compact then 20 else 26, if compact then 13 else 19, Color3.new(1, 1, 1), 900)
		name.TextWrapped = false
		name.TextScaled = false
		name.ZIndex = 4
		local want = UITheme.text_width(name.Text, name.TextSize, 900)
		local room = cw - (if compact then 18 else 30)
		if want > room then
			name.TextSize = math.max(10, math.floor(name.TextSize * room / want))
		end
		local line = Paint.text(b, if compact or cw < 255 then look.short else look.line, if compact then 10 else 16, h - (if compact then 22 elseif is_comp_wide then 49 else 36), cw - (if compact then 14 else 26), if compact then 14 else 20, if compact then 10 elseif is_comp_wide then 13 else 14, Color3.new(1, 1, 1), 600)
		line.ZIndex = 4
		line.TextTransparency = 0.12
		line.TextWrapped = false
		local lineWidth = UITheme.text_width(line.Text, line.TextSize, 600)
		if lineWidth > room then
			line.TextSize = math.max(9, math.floor(line.TextSize * room / lineWidth))
		end
		if m.id == "competitive" then
			local elo_target = line
			local elo_sz = if compact then 10 else 14
			if is_comp_wide then
				-- Keep "World · Super buildings" visible and show Elo cleanly on its own line below.
				local el = Paint.text(b, "", 16, h - 27, cw - 26, 18, 12, Color3.fromRGB(255, 228, 165), 700)
				el.ZIndex = 4
				el.TextWrapped = false
				elo_target = el
				elo_sz = 12
			end
			self._eloLine = elo_target
			self._short = compact or cw < 255
			self._eloSize, self._room = elo_sz, room
			self._eloKey = nil
			self:refresh_rating()
		end
		local play = Paint.box(b, if compact then 10 else 16, if compact then 9 else 16, if compact then 56 else 78, if compact then 18 else 26, Color3.new(1, 1, 1), 13)
		play.ZIndex = 4
		local pt = Paint.text(play, look.tag, 0, 0, if compact then 56 else 78, if compact then 18 else 26, if compact then 10 else 13, Paint.INK, 900, Enum.TextXAlignment.Center)
		pt.ZIndex = 5
		if m.id ~= "classic" then
			self._tags[m.id] = pt
			pt.Text = self._labels[m.id] or look.tag
		end
		local function to(y: number)
			TweenService:Create(b, TweenInfo.new(0.14, Enum.EasingStyle.Quad), { Position = UDim2.fromOffset(x, y) }):Play()
		end
		b.MouseEnter:Connect(function()
			to(-3)
			self.ctx:sfx("hover", -10.0)
			if self.on_hover then
				self.on_hover(m)
			end
		end)
		b.MouseLeave:Connect(function()
			to(3)
			if self.on_hover then
				self.on_hover(nil)
			end
		end)
		b.Activated:Connect(function()
			if self._busy then
				return
			end
			self.ctx:sfx("confirm")
			self.on_play(m.id)
		end)
		table.insert(self.cards, b)
	end
end

--- Mientras se arma la partida elegida: las fichas esperan apagadas.
function ModeCards.set_busy(self, on: boolean)
	self._busy = on
	for _, b in self.cards do
		b.BackgroundTransparency = if on then 0.5 else 0
	end
end

function ModeCards.refresh_rating(self)
	if not self._eloLine then return end
	local ses = self.ctx.session
	local s = CompetitiveRanks.label(if ses then ses.elo else nil, self._short)
	if s == self._eloKey then return end
	self._eloKey = s
	local width = UITheme.text_width(s, self._eloSize, 600)
	self._eloLine.TextSize = math.max(9, math.floor(self._eloSize * math.min(1, self._room / math.max(1, width))))
	self._eloLine.Text = s
end

function ModeCards.online_status(self, id: string, label: string)
	self._labels[id] = label
	if self._tags[id] then
		self._tags[id].Text = label
	end
end

return ModeCards
