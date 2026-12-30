--!nonstrict
-- CAMBIO PROPIO (2026-12-29, a pedido): al jugador nuevo se le pregunta si quiere el tutorial o elegir modo. RoWorld
-- lo mandaba de una a la partida del tutorial (14 % de los nuevos no empezaba ninguna): por eso el tutorial es el boton
-- grande, y elegir es un toque.
--   Welcome.new(ctx) -> { canvas, is_open, open(on_pick), close(), step() }     on_pick("tutorial" | "menu")
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")

local Welcome = {}
Welcome.__index = Welcome

function Welcome.new(ctx: any)
	return setmetatable({ ctx = ctx, canvas = UICtx.canvas(nil, "Welcome"), is_open = false }, Welcome)
end

function Welcome.close(self)
	self.is_open = false
	if self._root ~= nil then
		self._root:Destroy()
		self._root = nil
	end
end

function Welcome._pick(self, what: string)
	if not self.is_open then
		return
	end
	self.ctx:sfx("confirm")
	self:close()
	self._on_pick(what)
end

function Welcome.open(self, on_pick: (string) -> ())
	self._on_pick = on_pick
	self.is_open = true
	self:_draw()
end

function Welcome._draw(self)
	if self._root ~= nil then
		self._root:Destroy()
	end
	Paint.fit(self.canvas)
	local vp = self.ctx.vp
	self._vp, self._scale = vp, UITheme.scale
	local root = UICtx.make("TextButton", {
		Name = "WelcomeCard",
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(vp.X, vp.Y),
	}, self.canvas)
	self._root = root
	local w, h = math.min(430, vp.X - 32), 232
	local card = Paint.box(root, math.floor((vp.X - w) / 2), math.floor((vp.Y - h) / 2), w, h, Paint.PAPER, 18)
	local mid = Enum.TextXAlignment.Center
	Paint.text(card, "WELCOME, COMMANDER!", 16, 18, w - 32, 30, 22, Paint.INK, 900, mid)
	Paint.text(card, "First time here? Learn the basics in a couple of minutes.", 16, 50, w - 32, 24, 13, Paint.INK_2, 600, mid)
	local function button(name: string, text: string, y: number, bh: number, size: number, bg: Color3, fg: Color3, what: string)
		local b = UICtx.make("TextButton", {
			Name = name,
			Text = "",
			AutoButtonColor = true,
			BackgroundColor3 = bg,
			BorderSizePixel = 0,
			AnchorPoint = Vector2.zero,
			Position = UDim2.fromOffset(20, y),
			Size = UDim2.fromOffset(w - 40, bh),
		}, card)
		Paint.corner(b, 14)
		Paint.text(b, text, 0, 0, w - 40, bh, size, fg, 900, mid)
		b.Activated:Connect(function()
			self:_pick(what)
		end)
	end
	button("PlayTutorial", "PLAY THE TUTORIAL", 86, 62, 18, Paint.TEAL, Color3.new(1, 1, 1), "tutorial")
	button("ChooseMode", "I KNOW HOW TO PLAY", 160, 50, 15, Paint.PAPER_2, Paint.INK, "menu")
end

function Welcome.step(self)
	if self.is_open and (self._vp ~= self.ctx.vp or self._scale ~= UITheme.scale) then
		self:_draw()
	end
end

return Welcome
