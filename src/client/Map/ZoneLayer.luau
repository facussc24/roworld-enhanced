-- CAMBIO PROPIO (2026-12-28): la zona central en el mapa (Core/SimZone): un circulo dorado con su nombre.
-- Se escribe solo cuando cambia la vista; no repinta casillas.
local ZoneLayer = {}
ZoneLayer.__index = ZoneLayer

local GOLD = Color3.fromRGB(255, 209, 102)

function ZoneLayer.new(parent: Instance, view: any)
	local self = setmetatable({}, ZoneLayer) :: any
	self.view = view
	local f = Instance.new("Frame")
	f.Name = "Zone"
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = GOLD
	f.BackgroundTransparency = 0.88
	f.BorderSizePixel = 0
	f.ZIndex = 7
	f.Visible = false
	f.Parent = parent
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	local s = Instance.new("UIStroke")
	s.Color = GOLD
	s.Thickness = 3
	s.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 1)
	t.Position = UDim2.new(0.5, 0, 0, -6)
	t.Size = UDim2.fromOffset(200, 18)
	t.Font = Enum.Font.GothamBlack
	t.TextSize = 14
	t.TextColor3 = GOLD
	t.TextStrokeTransparency = 0.35
	t.ZIndex = 7
	t.Parent = f
	self.frame, self.stroke, self.label = f, s, t
	return self
end

function ZoneLayer.bind(self: any, state: any)
	self._state = state
	self._x = nil
end

function ZoneLayer.unbind(self: any)
	self._state = nil
	self.frame.Visible = false
end

function ZoneLayer.destroy(self: any)
	self.frame:Destroy()
end

function ZoneLayer.tick(self: any, _dt: number?)
	local st = self._state
	local z = if st ~= nil then st.zone else nil
	if z == nil or z.center == nil or st.map == nil then
		if self.frame.Visible then
			self.frame.Visible = false
		end
		return
	end
	local cam = self.view.rig
	local W = st.map.W
	local x, y = cam:map_to_screen(z.center % W + 0.5, z.center // W + 0.5)
	local d = z.radius * 2 * cam.scale
	if x ~= self._x or y ~= self._y or d ~= self._d or not self.frame.Visible then
		self._x, self._y, self._d = x, y, d
		self.frame.Position = UDim2.fromOffset(x, y)
		self.frame.Size = UDim2.fromOffset(d, d)
		self.frame.Visible = true
	end
	local text = "THE CROWN"
	if self.label.Text ~= text then
		self.label.Text = text
	end
	-- la corona disputandose late despacio; tomada, queda fija
	local want = if z.holder == 0 then 0.35 + 0.25 * math.sin(os.clock() * 2) else 0.1
	if math.abs(self.stroke.Transparency - want) > 0.02 then
		self.stroke.Transparency = want
	end
end

return ZoneLayer
