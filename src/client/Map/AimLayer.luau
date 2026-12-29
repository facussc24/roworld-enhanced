-- CAMBIO PROPIO (2026-12-29): hacia donde va cada ataque tuyo (Core/SimAttacks._aim_delay): una mira donde
-- tocaste y puntos que corren desde la punta del avance hasta ahi. Se va sola al llegar o al terminar el ataque.
local AimLayer = {}
AimLayer.__index = AimLayer
AimLayer.DOTS = 6
AimLayer.WAIT_S = 1.5
AimLayer.COLOR = Color3.fromRGB(255, 209, 102)

local function round(p: Instance)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = p
end

function AimLayer.new(parent: Instance, view: any)
	local root = Instance.new("Frame")
	root.Name = "Aims"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 15
	root.Parent = parent
	return setmetatable({ view = view, root = root, _marks = {} }, AimLayer)
end

function AimLayer._drop(self: any, own: number)
	local m = self._marks[own]
	if m ~= nil then
		m.gui:Destroy()
		self._marks[own] = nil
	end
end

function AimLayer._clear(self: any)
	for own in table.clone(self._marks) do
		self:_drop(own)
	end
end

function AimLayer.bind(self: any, state: any)
	self._state = state
	self:_clear()
end

function AimLayer.unbind(self: any)
	self._state = nil
	self:_clear()
end

function AimLayer.destroy(self: any)
	self.root:Destroy()
end

--- Uno por pais atacado: mandar otro ataque al mismo lo apunta de nuevo.
function AimLayer.mark(self: any, tile: number)
	local st = self._state
	if st == nil or type(tile) ~= "number" or tile < 0 then
		return
	end
	local own = st:tile_owner(tile)
	if own == st.local_owner then
		return
	end
	self:_drop(own)
	local g = Instance.new("Frame")
	g.BackgroundTransparency = 1
	g.Size = UDim2.fromScale(1, 1)
	g.Parent = self.root
	local ring = Instance.new("Frame")
	ring.BackgroundTransparency = 1
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Size = UDim2.fromOffset(20, 20)
	ring.ZIndex = 15
	round(ring)
	local s = Instance.new("UIStroke")
	s.Color = AimLayer.COLOR
	s.Thickness = 2.5
	s.Parent = ring
	local mid = Instance.new("Frame")
	mid.BackgroundColor3 = AimLayer.COLOR
	mid.BorderSizePixel = 0
	mid.AnchorPoint = Vector2.new(0.5, 0.5)
	mid.Position = UDim2.fromScale(0.5, 0.5)
	mid.Size = UDim2.fromOffset(6, 6)
	mid.ZIndex = 15
	round(mid)
	mid.Parent = ring
	ring.Parent = g
	local dots = {}
	for i = 1, AimLayer.DOTS do
		local d = Instance.new("Frame")
		d.BackgroundColor3 = AimLayer.COLOR
		d.BorderSizePixel = 0
		d.AnchorPoint = Vector2.new(0.5, 0.5)
		d.Size = UDim2.fromOffset(7, 7)
		d.ZIndex = 15
		round(d)
		d.Parent = g
		dots[i] = d
	end
	self._marks[own] = { gui = g, ring = ring, dots = dots, tile = tile, wait = AimLayer.WAIT_S, t = 0 }
end

function AimLayer.tick(self: any, dt: number?)
	local st = self._state
	if st == nil or next(self._marks) == nil then
		return
	end
	local me = st.local_owner
	local cam, W = self.view.rig, st.map.W
	local step = dt or 1 / 60
	for own, m in table.clone(self._marks) do
		local at = nil
		for _, a in st.attacks do
			if a.attacker == me and a.target == own then
				at = a
				break
			end
		end
		if st:tile_owner(m.tile) == me then
			-- llego: el efecto va atado a haberlo logrado
			local fx = self.view.layers.fx
			if fx ~= nil and at ~= nil then
				fx:pop(m.tile, AimLayer.COLOR)
			end
			self:_drop(own)
			continue
		end
		if at == nil then
			m.wait -= step
			if m.wait <= 0 then
				self:_drop(own)
				continue
			end
		else
			m.wait = AimLayer.WAIT_S
		end
		m.t += step
		local x, y = cam:map_to_screen(m.tile % W + 0.5, m.tile // W + 0.5)
		m.ring.Position = UDim2.fromOffset(x, y)
		local k = 20 + 4 * math.sin(m.t * 5)
		m.ring.Size = UDim2.fromOffset(k, k)
		local from = if at ~= nil then at.anchor_tile else -1
		local fx, fy = x, y
		if from ~= nil and from >= 0 then
			fx, fy = cam:map_to_screen(from % W + 0.5, from // W + 0.5)
		end
		local far = math.sqrt((x - fx) ^ 2 + (y - fy) ^ 2) > 34
		for i, d in m.dots do
			d.Visible = far
			if far then
				local p = ((i - 1) / #m.dots + m.t * 0.5) % 1
				d.Position = UDim2.fromOffset(fx + (x - fx) * p, fy + (y - fy) * p)
				d.BackgroundTransparency = 1 - math.sin(p * math.pi) * 0.95
			end
		end
	end
end

return AimLayer
