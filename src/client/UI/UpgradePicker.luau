--!nonstrict
-- CAMBIO PROPIO (2026-12-29): elegir una mejora de tres (Core/SimUpgrades, Data/Upgrades). Las cartas suben
-- sobre la barra sin frenar la partida ni tapar el mapa entero; "LATER" las guarda en un boton hasta que
-- se elija. Esperan a que termine el tutorial: una cosa por vez.
--   UpgradePicker.new(ctx, ui) -> { canvas, step(dt), reset() }
local TweenService = game:GetService("TweenService")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local Defs = UICtx.core("Defs")
local Data = UICtx.data("Upgrades")

local UpgradePicker = {}
UpgradePicker.__index = UpgradePicker

function UpgradePicker.new(ctx: any, ui: any)
	local self = setmetatable({}, UpgradePicker)
	self.ctx, self.ui = ctx, ui
	self.canvas = UICtx.canvas(nil, "Upgrades")
	self:reset()
	return self
end

function UpgradePicker.reset(self)
	self:_wipe()
	self._id, self._later, self._sent = 0, false, 0
end

function UpgradePicker._wipe(self)
	if self._root ~= nil then
		self._root:Destroy()
		self._root = nil
	end
	self._key = nil
end

--- Donde esta (para que los consejos no caigan encima), o nil.
function UpgradePicker.rect(self): Rect?
	local r = self._root
	if r == nil then
		return nil
	end
	local p, s = r.AbsolutePosition, r.AbsoluteSize
	local k = UITheme.scale
	return Rect.new(p.X / k, p.Y / k, (p.X + s.X) / k, (p.Y + s.Y) / k)
end

function UpgradePicker._bottom(self): number
	local bar = self.ui.bar
	return (if bar ~= nil and bar:is_visible_in_tree() then bar:top_edge() else self.ctx.vp.Y - self.ctx.insets.w) - 10
end

function UpgradePicker._pick(self, slot: number)
	self.ctx:sfx("confirm")
	self.ctx:send({ type = "upgrade", amount = slot })
	self._sent = self._id
	self:_wipe()
end

function UpgradePicker._chip(self)
	local root = UICtx.make("TextButton", {
		Name = "UpgradeChip",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Paint.GOLD,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(190, 44),
	}, self.canvas)
	Paint.corner(root, 22)
	Paint.text(root, "CHOOSE UPGRADE", 0, 0, 190, 44, 14, Paint.INK, 900, Enum.TextXAlignment.Center)
	root.Activated:Connect(function()
		self.ctx:sfx("open")
		self._later = false
		self:_wipe()
	end)
	TweenService:Create(root, TweenInfo.new(0.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
		BackgroundColor3 = Color3.fromRGB(255, 226, 150),
	}):Play()
	self._root = root
end

function UpgradePicker._cards(self, offer: any)
	local ctx = self.ctx
	local c = ctx.compact
	local room = ctx.vp.X - ctx.insets.x - ctx.insets.z - 20
	local gap = if c then 8 else 12
	local w = math.floor(math.min(if c then 206 else 236, (room - gap * 2) / 3))
	local h = if c then 62 else 96
	local head = if c then 24 else 30
	local W3 = w * 3 + gap * 2
	local root = UICtx.make("Frame", {
		Name = "UpgradeCards",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(W3, h + head),
	}, self.canvas)
	-- CAMBIO PROPIO (2026-12-29): cual es y cuando llega la proxima (no se entendia cada cuanto daban una)
	local st = ctx.state
	local age = if st ~= nil and st.playing_since >= 0 then st.tick - st.playing_since else 0
	local round, nxt = 1, nil
	for i, at in Data.AT do
		if age >= at then
			round = i
		elseif nxt == nil then
			nxt = at
		end
	end
	local say = (if offer.more == 1 then "BONUS PICK: YOU'RE NOT FIRST" else string.format("UPGRADE %d OF %d", round, #Data.AT))
		.. (if nxt ~= nil then "  ·  NEXT AT " .. UITheme.fmt_time(nxt / 10) else "  ·  LAST ONE")
	local tw = math.min(W3 - 150, if offer.more == 1 then 350 else 270)
	local tag = Paint.box(root, (W3 - tw) * 0.5, 0, tw, head - 4, Paint.NIGHT, (head - 4) / 2, 0.9)
	Paint.text(tag, say, 0, 0, tw, head - 4, if c then 11 else 12, Paint.GOLD, 900, Enum.TextXAlignment.Center)
	local later = UICtx.make("TextButton", {
		Text = "LATER",
		TextSize = if c then 11 else 12,
		TextColor3 = Paint.PAPER,
		FontFace = UITheme.font(800),
		AutoButtonColor = false,
		BackgroundColor3 = Paint.NIGHT,
		BackgroundTransparency = 0.15,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(W3 - 72, 0),
		Size = UDim2.fromOffset(72, head - 4),
	}, root)
	Paint.corner(later, 8)
	-- (el dedo tiene mas lugar que el dibujo)
	later.Activated:Connect(function()
		ctx:sfx("close")
		self._later = true
		self:_wipe()
	end)
	for slot = 1, 3 do
		local u = Data.LIST[offer[slot]]
		local col = Paint.UPGRADE[u.key]
		local x = (slot - 1) * (w + gap)
		local b = UICtx.make("TextButton", {
			Name = "Card" .. slot,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Paint.PAPER,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(x, head + 60),
			Size = UDim2.fromOffset(w, h),
			ZIndex = 2,
		}, root)
		Paint.corner(b, 12)
		UICtx.make("UIStroke", { Color = col, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
		local d = if c then 34 else 44
		local disc = Paint.box(b, 10, (h - d) * 0.5, d, d, col, d / 2)
		disc.ZIndex = 3
		local ic = Paint.icon(disc, u.icon, d * 0.22, d * 0.22, d * 0.56, Color3.new(1, 1, 1))
		ic.ZIndex = 4
		local tx = 10 + d + 10
		local n = Paint.text(b, u.name, tx, if c then 6 else 14, w - tx - 8, if c then 20 else 24, if c then 14 else 17, Paint.INK, 900)
		-- (en Double Gold se cobra el doble)
		local what = if u.gold ~= nil then string.format("+%d gold every second", u.gold * (ctx.state.gold_mult or 1)) else u.text
		local t = Paint.text(b, what, tx, if c then 25 else 38, w - tx - 8, if c then 34 else 48, if c then 12 else 14, Paint.INK_2, 600)
		t.TextYAlignment = Enum.TextYAlignment.Top
		n.ZIndex, t.ZIndex = 4, 4
		TweenService:Create(b, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out, 0, false, slot * 0.06), {
			Position = UDim2.fromOffset(x, head),
		}):Play()
		b.MouseEnter:Connect(function()
			b.BackgroundColor3 = Color3.new(1, 1, 1)
			b.Position = UDim2.fromOffset(x, head - 4)
		end)
		b.MouseLeave:Connect(function()
			b.BackgroundColor3 = Paint.PAPER
			b.Position = UDim2.fromOffset(x, head)
		end)
		b.Activated:Connect(function()
			self:_pick(slot)
		end)
	end
	self._root = root
end

function UpgradePicker.step(self, _dt: number)
	local ctx = self.ctx
	local st = ctx.state
	local offer = if st ~= nil and st.offers ~= nil then st.offers[ctx:me()] else nil
	local tut = self.ui.tutorial
	if
		offer == nil
		or st.phase ~= Defs.PHASE_PLAYING
		or ctx:mode() == UICtx.MODE_TITLE
		or not ctx:alive_player()
		or (tut ~= nil and tut.active)
		or self._sent == offer.round * 2 + (offer.more or 0)
		or self.ui.interact.aim_kind ~= ""
		-- (la ficha del pais elegido va en el mismo lugar: primero termina el ataque)
		or self.ui.target_card.is_open
	then
		if self._root ~= nil then
			self:_wipe()
		end
		return
	end
	local id = offer.round * 2 + (offer.more or 0)
	if id ~= self._id then
		self._id = id
		self._later = false
		ctx:sfx("star_get", -6.0)
	end
	-- (se arma de nuevo si cambio la oferta, la pantalla o si se guardo)
	local key = string.format("%d %s %d %d %.2f", id, tostring(self._later), ctx.vp.X, ctx.vp.Y, UITheme.scale)
	if key ~= self._key then
		self:_wipe()
		Paint.fit(self.canvas)
		if self._later then
			self:_chip()
		else
			self:_cards(offer)
		end
		self._key = key
	end
	local y = self:_bottom()
	if y ~= self._y or self._root.Position.Y.Offset ~= math.floor(y) then
		self._y = y
		self._root.Position = UDim2.fromOffset(math.floor((ctx.vp.X + ctx.insets.x - ctx.insets.z) * 0.5), math.floor(y))
	end
end

return UpgradePicker
