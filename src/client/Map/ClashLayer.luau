-- CAMBIO PROPIO (2026-12-29, V2): donde se esta peleando. Cada ataque contra otro pais chispea en la punta de su
-- avance: se ve de un vistazo que guerras hay en el mundo. Rojo si te atacan, dorado si atacas vos, blanco las
-- ajenas. Hasta MAX a la vez y solo lo que entra en pantalla; todo reciclado.
local ClashLayer = {}
ClashLayer.__index = ClashLayer
ClashLayer.MAX = 26
ClashLayer.BEAT_S = 0.7
local MINE, ON_ME, OTHER = Color3.fromRGB(255, 209, 102), Color3.fromRGB(255, 92, 76), Color3.fromRGB(255, 250, 235)

function ClashLayer.new(parent: Instance, view: any)
	local root = Instance.new("Frame")
	root.Name = "Clashes"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 14
	root.Parent = parent
	return setmetatable({ view = view, root = root, _pool = {}, _list = {}, _n = 0, _poll = 0, _t = 0 }, ClashLayer)
end

function ClashLayer.bind(self: any, state: any)
	self._state = state
	self._n = 0
end

function ClashLayer.unbind(self: any)
	self._state = nil
	self._n = 0
	for _, p in self._pool do
		p.gui.Visible = false
	end
end

function ClashLayer.destroy(self: any)
	self.root:Destroy()
end

function ClashLayer._slot(self: any, i: number): any
	local p = self._pool[i]
	if p == nil then
		local f = Instance.new("Frame")
		f.BackgroundTransparency = 1
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Rotation = 45
		f.ZIndex = 14
		f.Visible = false
		local s = Instance.new("UIStroke")
		s.Thickness = 2
		s.LineJoinMode = Enum.LineJoinMode.Miter
		s.Parent = f
		f.Parent = self.root
		p = { gui = f, stroke = s }
		self._pool[i] = p
	end
	return p
end

function ClashLayer.tick(self: any, dt: number?)
	local st = self._state
	if st == nil then
		return
	end
	local step = dt or 1 / 60
	self._t += step
	self._poll -= step
	local cam, W = self.view.rig, st.map.W
	if self._poll <= 0 then
		self._poll = 0.25
		local me, n = st.local_owner, 0
		local size = self.root.AbsoluteSize
		for aid, a in st.attacks do
			if n >= ClashLayer.MAX then
				break
			end
			if a.target > 0 and a.anchor_tile >= 0 and a.troops > 0 then
				local x, y = cam:map_to_screen(a.anchor_tile % W, a.anchor_tile // W)
				if x > -20 and y > -20 and x < size.X + 20 and y < size.Y + 20 then
					n += 1
					local e = self._list[n] or {}
					self._list[n] = e
					e.tile, e.seed = a.anchor_tile, (aid * 0.37) % 1
					e.col = if a.attacker == me then MINE elseif a.target == me then ON_ME else OTHER
					e.big = a.attacker == me or a.target == me
				end
			end
		end
		self._n = n
	end
	for i = 1, math.max(self._n, #self._pool) do
		local p = self:_slot(i)
		local on = i <= self._n
		if p.on ~= on then
			p.on = on
			p.gui.Visible = on
		end
		if on then
			local e = self._list[i]
			local x, y = cam:map_to_screen(e.tile % W + 0.5, e.tile // W + 0.5)
			local k = (self._t / ClashLayer.BEAT_S + e.seed) % 1
			local px = (if e.big then 6 else 4) + (if e.big then 16 else 9) * k
			p.gui.Position = UDim2.fromOffset(x, y)
			p.gui.Size = UDim2.fromOffset(px, px)
			p.stroke.Transparency = 0.15 + 0.85 * k
			if p.col ~= e.col then
				p.col = e.col
				p.stroke.Color = e.col
			end
		end
	end
end

return ClashLayer
