--!nonstrict
-- CAMBIO PROPIO (2026-12-29, V2): el menu empieza por los modos. Cinco fichas grandes, cada una con su color y su
-- dibujo de casillas: tocar una es jugarla ya, con el mapa y la dificultad de abajo. Antes eran tres pasos
-- (PLAY SOLO, elegir, START) y 14 de cada 100 nuevos no pasaban del titulo (Data/Tutorial).
--   ModeCards.new(ctx, on_play(mode_id)) -> { node, layout(w, compact) }
local TweenService = game:GetService("TweenService")
local W = require("./Widgets")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local GameModes = UICtx.data("GameModes")

local ModeCards = {}
ModeCards.__index = ModeCards

local LOOK = {
	classic = { col = Paint.TEAL, icon = "globe", line = "Conquer the world" },
	competitive = { col = Color3.fromRGB(214, 78, 84), icon = "star", line = "All weapons, upgrades" },
	double = { col = Color3.fromRGB(233, 160, 28), icon = "gold", line = "Twice the gold" },
	sink = { col = Paint.BLUE, icon = "atom", line = "Bombs sink the land" },
	crown = { col = Paint.PLUM, icon = "crown", line = "Hold the centre" },
}

function ModeCards.new(ctx: any, on_play: (string) -> ())
	local self = setmetatable({}, ModeCards)
	self.ctx, self.on_play = ctx, on_play
	self.node = W.Control.new()
	self.node:set_mouse_filter(W.MOUSE_IGNORE)
	self.canvas = UICtx.canvas(self.node.gui, "Modes")
	self.cards = {}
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
	local n = #GameModes.LIST
	local gap = if compact then 8 else 12
	local cw = math.floor((w - gap * (n - 1)) / n)
	local h = if compact then 78 else 132
	self.node:set_min_size(Vector2.new(w, h + 6))
	for i, m in GameModes.LIST do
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
		local px = if compact then 30 else 54
		local ic = Paint.icon(b, look.icon, cw - px - (if compact then 9 else 14), if compact then 8 else 12, px, Color3.new(1, 1, 1))
		ic.ZIndex = 4
		local name = Paint.text(b, string.upper(m.name), if compact then 10 else 16, h - (if compact then 40 else 62), cw - (if compact then 14 else 26), if compact then 20 else 26, if compact then 13 else 19, Color3.new(1, 1, 1), 900)
		name.TextWrapped = false
		name.TextScaled = false
		name.ZIndex = 4
		local want = UITheme.text_width(name.Text, name.TextSize, 900)
		local room = cw - (if compact then 18 else 30)
		if want > room then
			name.TextSize = math.max(10, math.floor(name.TextSize * room / want))
		end
		local line = Paint.text(b, look.line, if compact then 10 else 16, h - (if compact then 22 else 36), cw - (if compact then 14 else 26), if compact then 14 else 20, if compact then 10 else 14, Color3.new(1, 1, 1), 600)
		line.ZIndex = 4
		line.TextTransparency = 0.12
		line.TextWrapped = false
		local play = Paint.box(b, if compact then 10 else 16, if compact then 9 else 16, if compact then 40 else 62, if compact then 18 else 26, Color3.new(1, 1, 1), 13)
		play.ZIndex = 4
		local pt = Paint.text(play, "PLAY", 0, 0, if compact then 40 else 62, if compact then 18 else 26, if compact then 10 else 13, Paint.INK, 900, Enum.TextXAlignment.Center)
		pt.ZIndex = 5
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

return ModeCards
