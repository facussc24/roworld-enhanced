--!nonstrict
-- CAMBIO PROPIO (2026-12-29, V2): tu rango en el menu (Data/Ranks): sube solo jugando. Papel claro con las tiras
-- del grado; en un telefono es una linea.
--   RankCard.new(ctx) -> { canvas, refresh(x, y, compact) }
local UICtx = require("./UICtx")
local UITheme = require("./UITheme")
local Paint = require("./Paint")
local Ranks = UICtx.data("Ranks")
local CompetitiveRanks = UICtx.data("CompetitiveRanks")

local RankCard = {}
RankCard.__index = RankCard

function RankCard.new(ctx: any)
	return setmetatable({ ctx = ctx, canvas = UICtx.canvas(nil, "Rank") }, RankCard)
end

function RankCard.size(compact: boolean): (number, number)
	return if compact then 166 else 234, if compact then 40 else 78
end

function RankCard.refresh(self, x: number, y: number, compact: boolean)
	local ses = self.ctx.session
	local inv = if ses ~= nil then ses.inventory else nil
	local earned = if type(inv) == "table" then tonumber(inv.stars_earned) or 0 else 0
	local key = string.format("%d %d %s %d %.2f", x, y, tostring(compact), earned, UITheme.scale)
	local elo = if ses then ses.elo else nil
	key ..= CompetitiveRanks.label(elo) .. tostring(if elo then elo.games else 0)
	if key == self._key then
		return
	end
	self:close()
	self._key = key
	Paint.fit(self.canvas)
	if self._card ~= nil then
		self._card:Destroy()
	end
	local w, h = RankCard.size(compact)
	local n, name, k, left, nx = Ranks.of(earned)
	local card = Paint.box(self.canvas, x, y, w, h, Paint.PAPER, if compact then 10 else 14)
	self._card = card
	local d = if compact then 26 else 48
	local pad = if compact then 7 else 14
	local badge = Paint.box(card, pad, (h - d) * 0.5, d, d, Paint.NIGHT, if compact then 6 else 10)
	Paint.text(badge, tostring(n), 0, 0, d, d, if compact then 14 else 24, Paint.GOLD, 900, Enum.TextXAlignment.Center)
	local tx = pad + d + (if compact then 7 else 12)
	local tw = w - tx - pad
	Paint.text(card, string.upper(name) .. "  ›", tx, if compact then 5 else 11, tw, if compact then 16 else 22, if compact then 11 else 17, Paint.INK, 900)
	local bar = Paint.box(card, tx, if compact then 25 else 38, tw, if compact then 6 else 8, Paint.PAPER_2, 4)
	Paint.box(bar, 0, 0, math.max(5, tw * k), if compact then 6 else 8, Paint.TEAL, 4)
	if not compact then
		Paint.text(card, if nx ~= nil then UICtx.commas(left) .. " Stars to " .. nx else "Top rank", tx, 49, tw, 18, 12, Paint.INK_2, 700)
	end
	local hit = UICtx.make("TextButton", {
		Name = "Ranks", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 5,
	}, card)
	hit.Activated:Connect(function()
		self.ctx:sfx("click")
		if self._panel then
			self:close()
			return
		end
		-- Two columns so the whole ladder fits a landscape phone. Tap anywhere on it to close.
		local width = if compact then 304 else 372
		local height = 232
		local panel = UICtx.make("TextButton", {
			Name = "RankList", Text = "", AutoButtonColor = false, BorderSizePixel = 0,
			Position = UDim2.fromOffset(math.max(0, x + w - width), math.max(0, math.min(y, self.ctx.vp.Y - height - 6))),
			Size = UDim2.fromOffset(width, height), BackgroundColor3 = Paint.PAPER, ZIndex = 10,
		}, self.canvas)
		self._panel = panel
		Paint.corner(panel, 12)
		local function label(str, dx, dy, len, size, color, weight)
			local t = Paint.text(panel, str, dx, dy, len, 19, size, color, weight)
			t.TextWrapped, t.ZIndex = false, 11
		end
		label("CAREER   /   " .. UICtx.commas(earned) .. " STARS", 12, 8, width-42, 13, Paint.INK, 900)
		label("×", width-26, 7, 20, 19, Paint.INK, 900)
		label(if nx then UICtx.commas(left) .. " Stars to " .. nx else "Top rank", 12, 29, width-24, 12, Paint.INK_2, 700)
		local rows = math.ceil(#Ranks.LIST / 2)
		local column = (width-16)/2
		for i, r in Ranks.LIST do
			local dx = 8 + ((i-1) // rows) * column
			local dy = 53 + ((i-1) % rows) * 22
			if i == n then
				Paint.box(panel, dx, dy, column-2, 20, Paint.NIGHT, 5).ZIndex = 10
			end
			local color = if i == n then Paint.GOLD else Paint.INK
			label(r[1], dx+5, dy, column-62, 11, color, 700)
			label(UICtx.commas(r[2]), dx+column-54, dy, 53, 11, color, 800)
		end
		label("COMPETITIVE   /   " .. CompetitiveRanks.label(elo), 12, 186, width-24, 12, Paint.INK, 900)
		local note = "Fight another player to earn Elo"
		if elo and elo.games > 0 then
			note = string.format("Rated matches %d   ·   Last change %+d", elo.games, elo.last or 0)
		end
		label(note, 12, 206, width-24, 11, Paint.INK_2, 700)
		panel.Activated:Connect(function() self:close() end)
	end)
end

function RankCard.close(self)
	if self._panel then
		self._panel:Destroy()
		self._panel = nil
	end
end

return RankCard
