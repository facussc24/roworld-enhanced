--!nonstrict
-- CAMBIO PROPIO (2026-12-29): el resumen del final. La partida entera se repite en 9 segundos sobre un mapa chico
-- (UI/Recorder), con la curva de tu tierra contra la del mejor rival, y debajo tu rango y cuanto falta para el
-- siguiente (Data/Ranks). RoWorld solo muestra cuatro numeros.
--   Recap.new(ctx) -> { frame (GuiObject), open(rec), close(), step(dt), layout(x, y, w, stats?) }
local AssetService = game:GetService("AssetService")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local Ranks = UICtx.data("Ranks")

local Recap = {}
Recap.__index = Recap
Recap.PLAY_S = 9.0
Recap.HOLD_S = 2.5
Recap.WIDE_W = 520
Recap.WIDE_H = 126

local SEA = { 17, 38, 56 }
local EMPTY = { 226, 214, 186 }

function Recap.new(ctx: any)
	local self = setmetatable({}, Recap)
	self.ctx = ctx
	self.canvas = UICtx.canvas(nil, "Recap")
	self.canvas.Visible = false
	return self
end

function Recap.close(self)
	self._rec = nil
	self.canvas.Visible = false
	if self._img ~= nil then
		self._img:Destroy()
		self._img = nil
	end
	if self._card ~= nil then
		self._card:Destroy()
		self._card = nil
	end
end

--- Si hay algo para mostrar.
function Recap.ready(self): boolean
	return self._rec ~= nil
end

function Recap.open(self, rec: any)
	self:close()
	local st = rec._state
	if st == nil or #rec.frames < 4 then
		return
	end
	rec:capture() -- (el ultimo cuadro: como termino)
	local ok, img = pcall(function()
		return AssetService:CreateEditableImage({ Size = Vector2.new(rec.w, rec.h) })
	end)
	if not ok or img == nil then
		return
	end
	self._rec, self._img = { frames = rec.frames, w = rec.w, h = rec.h, since = st.playing_since }, img
	self._px = buffer.create(rec.w * rec.h * 4)
	self._me = st.local_owner or 0
	-- colores: los de la partida; los propios, mas vivos
	self._col = {}
	for id, o in st.owners do
		local c = o.color
		self._col[id] = { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }
	end
	self._land = buffer.create(rec.w * rec.h)
	local map = st.map
	local W, H = map.W, map.N // map.W
	for y = 0, rec.h - 1 do
		for x = 0, rec.w - 1 do
			local t = math.floor((y + 0.5) * H / rec.h) * W + math.floor((x + 0.5) * W / rec.w)
			buffer.writeu8(self._land, y * rec.w + x, if map:is_contestable(t) then 1 else 0)
		end
	end
	self._t, self._shown = 0, 0
	self.canvas.Visible = true
end

--- El mapa chico donde corre la repeticion.
function Recap._picture(self, card: Frame, x: number, y: number, w: number, h: number, size: number)
	local pic = UICtx.make("ImageLabel", {
		BackgroundColor3 = Paint.NIGHT,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ImageContent = Content.fromObject(self._img),
		ResampleMode = Enum.ResamplerMode.Pixelated,
	}, card)
	Paint.corner(pic, 8)
	self._clock = Paint.text(pic, "", 8, 5, 60, 16, size, Color3.new(1, 1, 1), 900)
	self._clock.TextStrokeTransparency = 0.5
end

--- El rango y cuanto falta para el siguiente: solo con lo ganado jugando.
function Recap._rank(self, card: Frame, x: number, y: number, w: number, big: boolean)
	local ses = self.ctx.session
	local inv = if ses ~= nil then ses.inventory else nil
	local earned = if type(inv) == "table" then tonumber(inv.stars_earned) or 0 else 0
	local _, name, k, left, nx = Ranks.of(earned)
	local h = if big then 22 else 16
	Paint.text(card, string.upper(name), x, y, w * 0.45, h, if big then 16 else 13, Paint.INK, 900)
	local to = if nx ~= nil then UICtx.commas(left) .. " Stars to " .. nx else "Top rank"
	Paint.text(card, to, x + w * 0.4, y, w * 0.6, h, if big then 13 else 11, Paint.INK_2, 700, Enum.TextXAlignment.Right)
	local bh = if big then 9 else 7
	local bar = Paint.box(card, x, y + h + 5, w, bh, Paint.PAPER_2, 5)
	local fill = Paint.box(bar, 0, 0, math.max(6, w * k), bh, Paint.TEAL, 5)
	fill.ZIndex = 2
	self._earned = earned
end

--- PC: una ficha parada de `w` de ancho. Telefono (`stats`: { {valor, nombre} }): acostada, con los numeros al lado del mapa.
function Recap.layout(self, x: number, y: number, w: number, stats: any?)
	local rec = self._rec
	if rec == nil then
		return
	end
	if self._card ~= nil then
		self._card:Destroy()
	end
	Paint.fit(self.canvas)
	self._last = { x, y, w, stats }
	self._shown, self._cursor = 0, nil
	if stats ~= nil then
		local h, pad = Recap.WIDE_H, 8
		local card = Paint.box(self.canvas, x, y, w, h, Paint.PAPER, 12)
		self._card, self.height = card, h
		local mh = h - pad * 2
		local mw = math.min(math.floor(mh * rec.w / rec.h), math.floor(w * 0.46))
		self:_picture(card, pad, pad, mw, mh, 11)
		local tx = pad + mw + 14
		local tw = w - tx - 12
		for i, s in stats do
			local cx = tx + ((i - 1) % 2) * tw * 0.5
			local cy = pad + ((i - 1) // 2) * 36
			Paint.text(card, s[1], cx, cy, tw * 0.5, 19, 16, Paint.INK, 900)
			Paint.text(card, s[2], cx, cy + 17, tw * 0.5, 13, 10, Paint.INK_2, 700)
		end
		self:_rank(card, tx, h - pad - 32, tw, false)
		return
	end
	local pad, head, chart = 14, 30, 46
	local mw = w - pad * 2
	local mh = math.min(math.floor(mw * rec.h / rec.w), 300)
	local h = pad + head + mh + chart + 58 + pad
	local card = Paint.box(self.canvas, x, y, w, h, Paint.PAPER, 14)
	self._card, self.height = card, h
	Paint.text(card, "YOUR MATCH IN 9 SECONDS", pad, pad - 4, mw, 26, 14, Paint.INK, 900)
	local pw = math.min(mw, math.floor(mh * rec.w / rec.h))
	self:_picture(card, pad + (mw - pw) * 0.5, pad + head, pw, mh, 13)
	-- tu tierra (tu color) contra la del mejor rival (al fondo)
	local cy, ch = pad + head + mh + 8, chart - 14
	local n = #rec.frames
	local top = 0.05
	for _, f in rec.frames do
		top = math.max(top, f.mine, f.best)
	end
	local cols = math.min(n, 60)
	local bw = mw / cols
	local mine = self._col[self._me] or { 38, 176, 158 }
	for i = 0, cols - 1 do
		local f = rec.frames[math.floor(i * (n - 1) / math.max(cols - 1, 1)) + 1]
		local bh = math.max(1, ch * f.best / top)
		Paint.box(card, pad + i * bw, cy + ch - bh, bw, bh, Paint.PAPER_2).ZIndex = 1
		local m = if f.mine > 0 then math.max(2, ch * f.mine / top) else 0
		Paint.box(card, pad + i * bw, cy + ch - m, math.max(bw - 1, 1), m, Color3.fromRGB(mine[1], mine[2], mine[3]), 0, 0.92).ZIndex = 2
	end
	self._cursor = Paint.box(card, pad, cy - 2, 2, ch + 4, Paint.CORAL, 1)
	self._cursor.ZIndex = 3
	self._span, self._pad = mw, pad
	self:_rank(card, pad, h - pad - 50, mw, true)
end

function Recap._draw(self, n: number)
	local rec = self._rec
	local f = rec.frames[n]
	local px, land, col = self._px, self._land, self._col
	local me = self._me
	for i = 0, rec.w * rec.h - 1 do
		local o = buffer.readu16(f.grid, i * 2)
		local c = if o > 0 and col[o] ~= nil then col[o] elseif buffer.readu8(land, i) == 1 then EMPTY else SEA
		local k = if o > 0 and o ~= me then 0.8 else 1
		buffer.writeu32(px, i * 4, math.floor(c[1] * k) + math.floor(c[2] * k) * 256 + math.floor(c[3] * k) * 65536 + 4278190080)
	end
	self._img:WritePixelsBuffer(Vector2.zero, Vector2.new(rec.w, rec.h), px)
	self._clock.Text = UITheme.fmt_time(math.max(0, f.tick - math.max(rec.since or 0, 0)) / 10)
	if self._cursor ~= nil then
		self._cursor.Position = UDim2.fromOffset(self._pad + (self._span - 2) * (n - 1) / math.max(#rec.frames - 1, 1), self._cursor.Position.Y.Offset)
	end
end

function Recap.step(self, dt: number)
	if self._rec == nil or self._card == nil then
		return
	end
	-- (las estrellas de esta partida llegan un momento despues: el rango sube a la vista)
	local ses = self.ctx.session
	local inv = if ses ~= nil then ses.inventory else nil
	if type(inv) == "table" and (tonumber(inv.stars_earned) or 0) ~= self._earned and self._last ~= nil then
		self:layout(table.unpack(self._last, 1, 4))
	end
	self._t = (self._t + dt) % (Recap.PLAY_S + Recap.HOLD_S)
	local n = #self._rec.frames
	local i = math.clamp(math.floor(self._t / Recap.PLAY_S * n) + 1, 1, n)
	if i ~= self._shown then
		self._shown = i
		self:_draw(i)
	end
end

return Recap
