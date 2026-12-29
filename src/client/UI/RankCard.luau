--!nonstrict
-- CAMBIO PROPIO (2026-12-29, V2): tu rango en el menu (Data/Ranks): sube solo jugando. Papel claro con las tiras
-- del grado; en un telefono es una linea.
--   RankCard.new(ctx) -> { canvas, refresh(x, y, compact) }
local UICtx = require("./UICtx")
local UITheme = require("./UITheme")
local Paint = require("./Paint")
local Ranks = UICtx.data("Ranks")

local RankCard = {}
RankCard.__index = RankCard

function RankCard.new(ctx: any)
	return setmetatable({ ctx = ctx, canvas = UICtx.canvas(nil, "Rank") }, RankCard)
end

function RankCard.size(compact: boolean): (number, number)
	return if compact then 132 else 232, if compact then 40 else 78
end

function RankCard.refresh(self, x: number, y: number, compact: boolean)
	local ses = self.ctx.session
	local inv = if ses ~= nil then ses.inventory else nil
	local earned = if type(inv) == "table" then tonumber(inv.stars_earned) or 0 else 0
	local key = string.format("%d %d %s %d %.2f", x, y, tostring(compact), earned, UITheme.scale)
	if key == self._key then
		return
	end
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
	Paint.text(card, string.upper(name), tx, if compact then 5 else 11, tw, if compact then 16 else 22, if compact then 11 else 17, Paint.INK, 900)
	local bar = Paint.box(card, tx, if compact then 25 else 38, tw, if compact then 6 else 8, Paint.PAPER_2, 4)
	Paint.box(bar, 0, 0, math.max(5, tw * k), if compact then 6 else 8, Paint.TEAL, 4)
	if not compact then
		Paint.text(card, if nx ~= nil then UICtx.commas(left) .. " Stars to " .. nx else "Top rank", tx, 49, tw, 18, 12, Paint.INK_2, 700)
	end
end

return RankCard
