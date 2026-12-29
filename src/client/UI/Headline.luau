--!nonstrict
-- CAMBIO PROPIO (2026-12-29): titulares grandes para lo que cambia la partida: una region ganada o perdida, un
-- pais conquistado, la mejora elegida. Uno por vez, 2,4 s, sin tapar el centro ni recibir toques.
--   Headline.new(ctx) -> { canvas, show(title, sub, color, sfx?), clear(), step(dt) }
local TweenService = game:GetService("TweenService")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")

local Headline = {}
Headline.__index = Headline
Headline.HOLD_S = 2.4
Headline.QUEUE = 3

function Headline.new(ctx: any)
	local self = setmetatable({}, Headline)
	self.ctx = ctx
	self.canvas = UICtx.canvas(nil, "Headline")
	self._queue = {}
	self._left = 0
	return self
end

function Headline.clear(self)
	table.clear(self._queue)
	self._left = 0
	if self._card ~= nil then
		self._card:Destroy()
		self._card = nil
	end
end

function Headline.show(self, title: string, sub: string, col: Color3, sfx: string?)
	if #self._queue >= Headline.QUEUE then
		table.remove(self._queue, 1)
	end
	table.insert(self._queue, { title, sub, col, sfx })
end

function Headline._open(self, q: any)
	Paint.fit(self.canvas)
	local ctx = self.ctx
	local c = ctx.compact
	local fs = if c then 24 else 34
	local w = math.max(UITheme.text_width(q[1], fs, 900, 1), UITheme.text_width(q[2], 14, 700)) + (if c then 44 else 64)
	w = math.min(w, ctx.vp.X - 24)
	local h = if c then 54 else 74
	local g = UICtx.make("CanvasGroup", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(ctx.vp.X * 0.5, ctx.vp.Y * (if c then 0.27 else 0.22)),
		Size = UDim2.fromOffset(w, h),
		GroupTransparency = 1,
	}, self.canvas)
	local band = Paint.box(g, 0, 0, w, h, Paint.NIGHT, 0, 0.86)
	UICtx.make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.16, 0),
			NumberSequenceKeypoint.new(0.84, 0),
			NumberSequenceKeypoint.new(1, 1),
		}),
	}, band)
	local line = Paint.box(g, w * 0.5, h - 3, 0, 3, q[3])
	line.AnchorPoint = Vector2.new(0.5, 0)
	Paint.text(g, q[1], 0, if c then 3 else 6, w, if c then 30 else 40, fs, q[3], 900, Enum.TextXAlignment.Center)
	Paint.text(g, q[2], 0, if c then 31 else 45, w, 18, if c then 13 else 15, Paint.PAPER, 600, Enum.TextXAlignment.Center)
	local sc = UICtx.make("UIScale", { Scale = 1.25 }, g)
	TweenService:Create(sc, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	TweenService:Create(g, TweenInfo.new(0.16), { GroupTransparency = 0 }):Play()
	TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Quart), { Size = UDim2.fromOffset(w * 0.7, 3) }):Play()
	self._card = g
	self._left = Headline.HOLD_S
	if q[4] ~= nil then
		ctx:sfx(q[4], -4.0)
	end
end

function Headline.step(self, dt: number)
	if self._card == nil then
		local q = table.remove(self._queue, 1)
		if q ~= nil then
			self:_open(q)
		end
		return
	end
	local before = self._left
	self._left -= dt
	if before > 0.3 and self._left <= 0.3 then
		TweenService:Create(self._card, TweenInfo.new(0.28), { GroupTransparency = 1 }):Play()
	elseif self._left <= 0 then
		self._card:Destroy()
		self._card = nil
	end
end

return Headline
