--!nonstrict
-- CAMBIO PROPIO (2026-12-29): tus regiones (Core/SimRegions). A la izquierda, chico: la region que tenes mas
-- cerca de dominar con su barra, y cuantas ya son tuyas. No recibe toques: el mapa se arrastra por debajo.
-- Debajo, mientras hay una coalicion (Core/SimCoalition), contra quien es.
--   RegionCard.new(ctx, ui, headline) -> { canvas, step(dt), on_changed(n, holder, before) }
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")
local Paint = require("./Paint")
local Defs = UICtx.core("Defs")
local SimRegions = UICtx.core("SimRegions")
local SimCoalition = UICtx.core("SimCoalition")

local RegionCard = {}
RegionCard.__index = RegionCard
RegionCard.W = 186

function RegionCard.new(ctx: any, ui: any, headline: any)
	local self = setmetatable({}, RegionCard)
	self.ctx, self.ui, self.headline = ctx, ui, headline
	local canvas = UICtx.canvas(nil, "Regions")
	self.canvas = canvas
	local W = RegionCard.W
	local card = Paint.box(canvas, 0, 0, W, 50, Paint.NIGHT, 10, 0.82)
	card.Visible = false
	self.card = card
	self._stripe = Paint.box(card, 0, 8, 3, 34, Paint.GOLD, 2)
	self._name = Paint.text(card, "", 12, 5, W - 62, 18, 13, Paint.PAPER, 800)
	self._name.TextTruncate = Enum.TextTruncate.AtEnd
	self._name.TextWrapped = false
	self._pct = Paint.text(card, "", W - 62, 5, 52, 18, 13, Paint.GOLD, 800, Enum.TextXAlignment.Right)
	local bar = Paint.box(card, 12, 26, W - 22, 6, Color3.new(1, 1, 1), 3, 0.16)
	self._fill = Paint.box(bar, 0, 0, 0, 6, Paint.TEAL, 3)
	self._goal = Paint.box(bar, (W - 22) * SimRegions.HOLD_SHARE - 1, -2, 2, 10, Paint.GOLD, 1)
	self._sub = Paint.text(card, "", 12, 33, W - 22, 14, 11, Paint.PAPER_2, 600)
	self._sub.TextWrapped = false
	self._sub.TextTruncate = Enum.TextTruncate.AtEnd
	local co = Paint.box(canvas, 0, 0, W, 24, Paint.CORAL, 8, 0.92)
	co.Visible = false
	self.coal = co
	self._coal_text = Paint.text(co, "", 8, 0, W - 16, 24, 11, Color3.new(1, 1, 1), 800)
	self._coal_text.TextWrapped = false
	self._coal_text.TextTruncate = Enum.TextTruncate.AtEnd
	self._small = UICtx.make("UIScale", { Scale = 1 }, card)
	self._t = 0
	return self
end

--- Lo que se cobra por segundo de verdad: en Double Gold, el doble.
local function pay(st: any, held: number): number
	return SimRegions.pay(held) * (st.gold_mult or 1)
end

local function gold_text(st: any, held: number): string
	local more = pay(st, held) - pay(st, held - 1)
	return "+" .. UICtx.commas(more) .. " gold every second while you hold it"
end

--- La region sin dominar donde `id` tiene mas parte (y al menos algo de tierra).
function RegionCard.nearest(rg: any, id: number): (number, number)
	local best, bs = 0, 0.02
	for n in rg.list do
		if rg.holder[n] ~= id then
			local s = rg:share(n, id)
			if s > bs then
				best, bs = n, s
			end
		end
	end
	return best, bs
end

function RegionCard.on_changed(self, n: number, holder: number, before: number)
	local ctx = self.ctx
	local st = ctx.state
	local me = ctx:me()
	if st == nil or st.regions == nil or me == 0 or not ctx:alive_player() then
		return
	end
	local rg = st.regions
	local name = string.upper(rg.list[n].name)
	if holder == me then
		self.headline:show(name .. " IS YOURS", gold_text(st, rg:held(me)), Paint.GOLD, "star_get")
	elseif before == me then
		local who = if holder > 0 then st:owner_name(holder) .. " took it" else string.format("You dropped below %d%% of it", SimRegions.LOSE_SHARE * 100)
		self.headline:show(name .. " LOST", who, Paint.CORAL, "under_attack")
	end
end

function RegionCard.on_coalition(self, id: number, before: number)
	local ctx = self.ctx
	local st = ctx.state
	local me = ctx:me()
	if st == nil or me == 0 or not ctx:alive_player() then
		return
	end
	if id == me then
		self.headline:show("EVERYONE IS AGAINST YOU", "You are running away with it: attacks on you cost less now", Paint.CORAL, "under_attack")
	elseif id > 0 then
		local less = math.floor((1 - SimCoalition.LOSS) * 100 + 0.5)
		self.headline:show("COALITION AGAINST " .. string.upper(st:owner_name(id)), string.format("Attacking them costs %d%% fewer troops", less), Paint.CORAL, "alliance")
	elseif before == me then
		self.headline:show("THE COALITION IS OVER", "They no longer fear you", Paint.TEAL)
	end
end

--- En Classic, desde que parte de una region es tuya se muestra su tarjeta (se gana con SimRegions.HOLD_SHARE).
RegionCard.NEAR = 0.2
function RegionCard.step(self, dt: number)
	self._t -= dt
	if self._t > 0 then
		return
	end
	self._t = 0.5
	local ctx = self.ctx
	local st = ctx.state
	local rg = if st ~= nil then st.regions else nil
	local me = ctx:me()
	local tut = self.ui.tutorial
	if
		st == nil
		or st.phase ~= Defs.PHASE_PLAYING
		or ctx:mode() == UICtx.MODE_TITLE
		or not ctx:alive_player()
		or (tut ~= nil and tut.active)
	then
		self.card.Visible = false
		self.coal.Visible = false
		return
	end
	self:_coalition(st, me)
	if rg == nil then -- (Classic)
		self.card.Visible = false
		return
	end
	local n, share = RegionCard.nearest(rg, me)
	local held = rg:held(me)
	-- CAMBIO PROPIO: en Classic aparece recien al acercarse, para no marear al que empieza
	if st.plain and share < RegionCard.NEAR then
		n = 0
	end
	if n == 0 and held == 0 then
		self.card.Visible = false
		return
	end
	Paint.fit(self.canvas)
	local W = RegionCard.W
	if n > 0 then
		local h = rg.holder[n]
		self._name.Text = rg.list[n].name
		self._pct.Text = string.format("%d%%", math.floor(share * 100))
		self._fill.Size = UDim2.fromOffset(math.min(share, 1) * (W - 22), 6)
		self._sub.Text = if h > 0
			then string.format("%s has it: cut them to %d%%", st:owner_name(h), SimRegions.LOSE_SHARE * 100)
			else string.format("Conquer %d%%: +%s gold/s", SimRegions.HOLD_SHARE * 100, UICtx.commas(pay(st, held + 1) - pay(st, held)))
	else
		self._name.Text = if held == 1 then rg.list[table.find(rg.holder, me)].name .. " is yours" else string.format("%d held", held)
		self._pct.Text = ""
		self._fill.Size = UDim2.fromOffset(W - 22, 6)
		self._sub.Text = string.format("+%s gold/s", UICtx.commas(pay(st, held)))
	end
	self._stripe.BackgroundColor3 = if held > 0 then Paint.GOLD else Paint.TEAL
	self._small.Scale = if ctx.compact then 0.84 else 1
	local vp, ins = ctx.vp, ctx.insets
	self.card.Position = UDim2.fromOffset(math.floor(ins.x + 12), math.floor(vp.Y * (if ctx.compact then 0.34 else 0.2)))
	self.card.Visible = true
end

function RegionCard._coalition(self, st: any, me: number)
	local id = st.coalition or 0
	self.coal.Visible = id > 0
	if id > 0 then
		Paint.fit(self.canvas)
		self._coal_text.Text = if id == me then "ALL AGAINST YOU" else "ALL AGAINST " .. string.upper(st:owner_name(id))
		local ctx = self.ctx
		local y = ctx.vp.Y * (if ctx.compact then 0.34 else 0.2) + (if ctx.compact then 46 else 56)
		self.coal.Position = UDim2.fromOffset(math.floor(ctx.insets.x + 12), math.floor(y))
	end
end

return RegionCard
