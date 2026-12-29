--!nonstrict
-- CAMBIO PROPIO (2026-12-28): una linea debajo del marcador que dice como va la zona central
-- (Core/SimZone): cuando abre la corona, quien la tiene y cuanto le falta.
--   ZoneStatus.new(ctx, ui)     ui: UIRoot (top)
--   ZoneStatus.message(zone, me, age, name) -> (texto, estado)   (puro)
local UITheme = require("./UITheme")
local W = require("./Widgets")
local GlassPanel = require("./GlassPanel")
local UICtx = require("./UICtx")
local Defs = UICtx.core("Defs")
local SimZone = UICtx.core("SimZone")

local ZoneStatus = W.class(W.Control)

ZoneStatus.EVERY_S = 0.5

function ZoneStatus.message(z: any, me: number, age: number, name: string): (string, string)
	if age < SimZone.OPEN_TICKS then
		return "THE CROWN opens in " .. UITheme.fmt_time((SimZone.OPEN_TICKS - age) / 10), "wait"
	end
	if z.holder == 0 then
		return string.format("THE CROWN is free: take %d%% of the centre", SimZone.HOLD_SHARE * 100), "open"
	end
	local left = UITheme.fmt_time(math.max(0, SimZone.HOLD_TICKS - z.held) / 10)
	if z.holder == me then
		return "YOU hold the Crown: win in " .. left, "mine"
	end
	return string.format("%s holds the Crown: wins in %s", name, left), "danger"
end

function ZoneStatus.new(c: any, ui: any)
	local self = setmetatable({}, ZoneStatus.__mt)
	W.Control._init(self)
	self.ctx, self.ui = c, ui
	self._t = 0
	self:set_mouse_filter(W.MOUSE_IGNORE)
	self:set_anchors_and_offsets_preset(W.PRESET_FULL_RECT)
	local card = GlassPanel.new(12.0, 6.0, UITheme.R_MD, true, 14)
	card:set_mouse_filter(W.MOUSE_IGNORE)
	self._card = card
	self._text = UITheme.label("", 13, 700, UITheme.TEXT)
	self._text:set_alignment(W.ALIGN_CENTER)
	card:add_child(self._text)
	self:add_child(card)
	card:set_visible(false)
	self:set_process(true)
	return self
end

function ZoneStatus._place(self)
	local ctx = self.ctx
	self._card:reset_size()
	local sz = self._card:get_combined_minimum_size()
	local y = ctx.insets.y + (if ctx.compact then 58.0 else 74.0)
	local top = self.ui.top
	if top ~= nil and top.panel ~= nil and top.panel:is_visible_in_tree() then
		y = math.max(y, top.panel:get_global_rect().Max.Y + 6.0)
	end
	UICtx.move_node(self._card, Vector2.new(math.floor((ctx.vp.X - sz.X) * 0.5), math.floor(y)))
	-- las metas cortas van debajo: se corren cuando este cartel aparece o cambia de lugar
	local b = math.floor(y + sz.Y)
	if b ~= self._bottom then
		self._bottom = b
		self.ui.early_goals:apply_layout()
	end
end

--- Donde termina (las metas cortas van abajo), o nil si no se ve.
function ZoneStatus.bottom(self): number?
	return if self._card.visible then self._bottom else nil
end

function ZoneStatus._process(self, delta: number)
	self._t -= delta
	if self._t > 0 then
		return
	end
	self._t = ZoneStatus.EVERY_S
	local ctx = self.ctx
	local st = ctx.state
	if
		st == nil
		or st.zone == nil
		or st.zone.center == nil
		or st.map == nil
		or st.phase ~= Defs.PHASE_PLAYING
		or ctx:mode() == UICtx.MODE_TITLE
	then
		if self._card.visible then
			self._card:set_visible(false)
		end
		return
	end
	local z, me = st.zone, ctx:me()
	local age = st.tick - math.max(0, tonumber(st.playing_since) or 0)
	local text, kind = ZoneStatus.message(z, me, age, if z.holder > 0 then st:owner_name(z.holder) else "")
	if text ~= self._last then
		self._last = text
		self._text:set_text(text)
	end
	if kind ~= self._kind then
		self._kind = kind
		local col = if kind == "danger" then UITheme.RED elseif kind == "mine" then UITheme.GREEN else UITheme.GOLD
		self._card:set_accent(col)
		self._card:set_border(UITheme.c(col, 0.5))
		if kind == "danger" or kind == "mine" then
			ctx:sfx("confirm", -4.0)
		end
	end
	self._card:set_visible(true)
	self:_place()
end

return ZoneStatus
