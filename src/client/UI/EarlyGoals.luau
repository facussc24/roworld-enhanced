--!nonstrict
-- CAMBIO PROPIO (2026-12-28): la tarjeta de las metas cortas (Data/EarlyGoals: cuales y por que).
-- Va en el lugar de la tarjeta del tutorial, cuando esta termino. Muestra una meta por vez, con su
-- barra y su premio. El oro se paga solo, en el momento; no hay nada que tocar ni que esperar.
--
--   EarlyGoals.new(ctx, ui)     ui: UIRoot (tutorial, telemetry)
--   .reached (Signal: number)   se cumplio la meta numero n
local UITheme = require("./UITheme")
local W = require("./Widgets")
local GlassPanel = require("./GlassPanel")
local UICtx = require("./UICtx")
local Signal = UITheme.core("Signal")
local Defs = UICtx.core("Defs")
local Data = UICtx.data("EarlyGoals")

local EarlyGoals = W.class(W.Control)

--- Cuanto queda en verde la tarjeta de una meta cumplida, y la ultima.
EarlyGoals.DONE_S = 2.6
EarlyGoals.LAST_S = 5.0

function EarlyGoals.new(c: any, ui: any)
	local self = setmetatable({}, EarlyGoals.__mt)
	W.Control._init(self)
	self.ctx = c
	self.ui = ui
	self.reached = Signal.new()
	self._state = nil
	self._i = 1
	self._flash = 0.0
	self._hidden = false
	self._shown = 0
	self:set_mouse_filter(W.MOUSE_IGNORE)
	self:set_anchors_and_offsets_preset(W.PRESET_FULL_RECT)
	local card = GlassPanel.new(12.0, 8.0, UITheme.R_MD, true, 18)
	self._card = card
	local h = UITheme.hbox(10)
	card:add_child(h)
	self._count = UITheme.label("1 / 5", 12, 800, UITheme.AMBER)
	self._count.size_flags_vertical = W.SHRINK_CENTER
	h:add_child(self._count)
	local v = UITheme.vbox(5)
	v.size_flags_horizontal = W.EXPAND_FILL
	v.size_flags_vertical = W.SHRINK_CENTER
	self._body = v
	self._text = UITheme.label("", 14, 700, UITheme.TEXT)
	self._text:set_autowrap(true)
	v:add_child(self._text)
	local bar = UICtx.make("Frame", {
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.85,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 0, 5),
	})
	UICtx.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, bar)
	self._fill = UICtx.make("Frame", {
		BackgroundColor3 = UITheme.AMBER,
		BorderSizePixel = 0,
		Size = UDim2.fromScale(0, 1),
	}, bar)
	UICtx.make("UICorner", { CornerRadius = UDim.new(0.5, 0) }, self._fill)
	self._bar = W.wrap(bar)
	self._bar:set_min_size(Vector2.new(0, 5))
	self._bar:set_mouse_filter(W.MOUSE_IGNORE)
	v:add_child(self._bar)
	h:add_child(v)
	self._hide = UITheme.button("Hide", "GhostButton", "", 36.0)
	self._hide:set_font_size(12)
	self._hide:set_min_size(Vector2.new(52, 36))
	self._hide.size_flags_vertical = W.SHRINK_CENTER
	self._hide.pressed:Connect(function()
		-- la tarjeta se achica (el numero y SHOW) y se puede volver a abrir; las metas se siguen pagando
		self:_fold(not self._hidden)
	end)
	h:add_child(self._hide)
	self:add_child(card)
	card:set_visible(false)
	self:set_process(true)
	return self
end

function EarlyGoals._fold(self, on: boolean)
	self._hidden = on
	self._body:set_visible(not on)
	self._hide:set_text(if on then "Show" else "Hide")
	self:_place()
end

function EarlyGoals._tint(self, col: any)
	self._card:set_accent(col)
	self._card:set_border(UITheme.c(col, 0.5))
	UITheme.set_font_color(self._count, col)
	self._fill.BackgroundColor3 = col
end

--- Arriba al centro, siempre debajo del marcador: queda mas tiempo que el tutorial y no puede taparlo.
function EarlyGoals._place(self)
	local ctx = self.ctx
	local vp, ins, c = ctx.vp, ctx.insets, ctx.compact
	self._text:set_font_size(if c then 13 else 15)
	self._text:set_min_size(Vector2.new(if c then 200 else 260, 0))
	self._card:reset_size()
	local sz = self._card:get_combined_minimum_size()
	local x = math.clamp((vp.X - sz.X) * 0.5, ins.x + 8.0, math.max(ins.x + 8.0, vp.X - ins.z - sz.X - 8.0))
	local y = ins.y + (if c then 62.0 else 74.0)
	local top = self.ui.top
	if top ~= nil and top.panel ~= nil and top.panel:is_visible_in_tree() then
		y = math.max(y, top.panel:get_global_rect().Max.Y + 8.0)
	end
	local zone = self.ui.zone_status
	y = math.max(y, (zone ~= nil and zone:bottom() or 0) + 6.0)
	UICtx.move_node(self._card, Vector2.new(math.floor(x), math.floor(y)))
end

function EarlyGoals.apply_layout(self)
	if self._card.visible then
		self:_place()
	end
end

local function gold_text(n: number): string
	return string.format("+%dK gold", math.floor(n / 1000))
end

function EarlyGoals._show_goal(self)
	local goal = Data.GOALS[self._i]
	self._shown = self._i
	self._count:set_text(string.format("%d / %d", self._i, #Data.GOALS))
	self._text:set_text(string.format("Take %s%% of the world: %s", Data.percent(goal.share), gold_text(goal.gold)))
	self._bar:set_visible(true)
	self:_tint(UITheme.AMBER)
	self._card:set_visible(true)
	self:_place()
	UICtx.pop_in(self._card, 0.0, 0.94, 0.3, true)
end

function EarlyGoals._reach(self, sim: any)
	local goal = Data.GOALS[self._i]
	local me = self.ctx:me()
	sim.o_gold[me] = (sim.o_gold[me] or 0) + goal.gold
	self.reached:Fire(self._i)
	self._i += 1
	local last = self._i > #Data.GOALS
	self._flash = if last then EarlyGoals.LAST_S else EarlyGoals.DONE_S
	if not self._hidden and self:_free() then
		self._text:set_text(
			gold_text(goal.gold) .. (if last then "! You're a real power now. 80% wins it all" else "! Spend it on a building")
		)
		self._bar:set_visible(false)
		self:_tint(UITheme.GREEN)
		self._card:set_visible(true)
		self:_place()
	end
	self.ctx:sfx("confirm", -2.0)
end

--- La tarjeta del tutorial ya no esta: el lugar esta libre.
function EarlyGoals._free(self): boolean
	local tut = self.ui.tutorial
	return tut == nil or not (tut.active or tut._card.visible)
end

function EarlyGoals._process(self, delta: number)
	local ctx = self.ctx
	local s = ctx.state
	if s ~= self._state then
		-- otra partida (o ninguna)
		self._state = s
		self._i, self._flash, self._shown, self._applies = 1, 0.0, 0, nil
		self:_fold(false)
		self._card:set_visible(false)
	end
	if s == nil or ctx:mode() ~= UICtx.MODE_SOLO or s.phase ~= Defs.PHASE_PLAYING or not ctx:alive_player() then
		self._card:set_visible(false)
		return
	end
	if self._applies == nil then
		self._applies = Data.applies(self.ui.telemetry:matches_before())
	end
	local tut = self.ui.tutorial
	-- mientras el tutorial ensenia, no hay metas: una cosa por vez
	if not self._applies or (tut ~= nil and tut.active) then
		return
	end
	if self._flash > 0.0 then
		self._flash -= delta
		if self._flash > 0.0 then
			return
		end
		self._card:set_visible(false)
	end
	if self._i > #Data.GOALS then
		return
	end
	local share = ctx:win_share(ctx:me())
	if share >= Data.GOALS[self._i].share then
		local sim = ctx:session_call("local_sim")
		if sim ~= nil and type(sim.o_gold) == "table" then
			self:_reach(sim)
		end
		return
	end
	-- en un telefono el consejo y la meta caen en el mismo lugar: primero el consejo
	local coach = self.ui.coach
	if ctx.compact and coach ~= nil and coach._card.visible then
		self._card:set_visible(false)
		self._shown = 0
		return
	end
	if not self:_free() then
		return
	end
	if self._shown ~= self._i or not self._card.visible then
		self:_show_goal()
	end
	self._fill.Size = UDim2.fromScale(Data.progress(self._i, share), 1)
end

return EarlyGoals
