--!nonstrict
-- CAMBIO PROPIO: dos accesos de Conquistia. El saldo va donde se gasta, en Skins.
local UITheme = require("./UITheme")
local W = require("./Widgets")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local Signal = UITheme.core("Signal")
local Shortcut = W.class(W.Control)
Shortcut.PHONE_K = 0.72

function Shortcut.new(ctx, kind)
	local self = setmetatable({}, Shortcut.__mt)
	W.Control._init(self)
	self.ctx = ctx
	self.pressed = Signal.new()
	self:set_mouse_filter(W.MOUSE_IGNORE)
	self._canvas = UICtx.canvas(self.gui, kind)
	local skins = kind == "skins"
	local accent = if skins then Paint.GOLD else Paint.TEAL
	local b = UICtx.make("TextButton", {
		Name = "Open", Text = "", Size = UDim2.fromOffset(112, 70),
		BackgroundColor3 = Paint.NIGHT, BorderSizePixel = 0,
	}, self._canvas)
	Paint.corner(b, 11)
	UICtx.make("UIStroke", { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = accent, Thickness = 1.5 }, b)
	if skins then
		for i, color in { Paint.TEAL, Paint.CORAL, Paint.GOLD } do
			local chip = Paint.box(b, 4 + (i-1)*5, 10, 9, 16, color, 2)
			chip.Rotation = 15
		end
	else
		Paint.icon(b, "arsenal", 7, 8, 20, accent)
	end
	Paint.text(b, string.upper(kind), 30, 7, 80, 22, 14, Paint.PAPER, 900)
	Paint.box(b, 10, 34, 92, 1, accent, nil, 0.5)
	self._caption = Paint.text(b, if skins then "COLLECTION" else "WEAPONS", 4, 39, 104, 24, 13, accent, 800, Enum.TextXAlignment.Center)
	self._skins = skins
	b.Activated:Connect(function()
		ctx:sfx("click")
		self.pressed:Fire()
	end)
	b.MouseEnter:Connect(function()
		if not ctx.touch then ctx:sfx("hover", -12) end
	end)
	self:set_scale(1)
	return self
end

function Shortcut.size_px(self)
	return Vector2.new(112, 70) * self._k
end

function Shortcut.set_scale(self, k)
	self._k = k
	self._canvas.Scale.Scale = UITheme.scale * k
	self:set_min_size(self:size_px())
end

function Shortcut.bind(self, session)
	if not self._skins or not session or self._bound == session then return end
	self._bound = session
	session.inventory_changed:Connect(function() self:refresh() end)
	self:refresh()
end

function Shortcut.refresh(self)
	local inv = self._bound and self._bound.inventory
	if self._skins and inv and inv.loaded then
		self._caption.Text = "★ " .. UICtx.commas(inv.stars or 0)
	end
end

return Shortcut
