-- CAMBIO PROPIO (2026-12-29): los nombres de las regiones sobre el mapa, como en un atlas: letras separadas y
-- suaves; cuando alguien la domina, con una estrella y su color. Doce textos: se mueven con la camara y se
-- escriben solo cuando cambian.
local RS = game:GetService("ReplicatedStorage")
local Defs = require(RS:WaitForChild("Airfront"):WaitForChild("Core"):WaitForChild("Defs")) :: any

local RegionLayer = {}
RegionLayer.__index = RegionLayer
RegionLayer.FONT = Font.fromEnum(Enum.Font.Garamond)
RegionLayer.TILES = 15 -- alto de la letra, en casillas
RegionLayer.MIN_PX, RegionLayer.MAX_PX = 11, 30

local function spaced(s: string): string
	return (string.gsub(string.upper(s), "(.)", "%1 "))
end

function RegionLayer.new(parent: Instance, view: any)
	local self = setmetatable({}, RegionLayer) :: any
	self.view = view
	local root = Instance.new("Frame")
	root.Name = "Regions"
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 3
	root.Parent = parent
	self.root = root
	self._labels = {}
	return self
end

function RegionLayer.bind(self: any, state: any)
	self._state = state
	self:_clear()
end

function RegionLayer._clear(self: any)
	for _, l in self._labels do
		l.gui:Destroy()
	end
	table.clear(self._labels)
end

function RegionLayer.unbind(self: any)
	self._state = nil
	self:_clear()
end

function RegionLayer.destroy(self: any)
	self.root:Destroy()
end

function RegionLayer.tick(self: any, _dt: number?)
	local st = self._state
	local rg = if st ~= nil then st.regions else nil
	local on = rg ~= nil and not self.view:is_attract()
	if self.root.Visible ~= on then
		self.root.Visible = on
	end
	if not on then
		return
	end
	local cam = self.view.rig
	local px = math.clamp(RegionLayer.TILES * cam.scale, RegionLayer.MIN_PX, RegionLayer.MAX_PX)
	-- de muy cerca el nombre estorba: se va apagando
	local fade = math.clamp((cam.scale - 3) / 3, 0, 1)
	for n, r in rg.list do
		local l = self._labels[n]
		if l == nil then
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.AnchorPoint = Vector2.new(0.5, 0.5)
			t.Size = UDim2.fromOffset(10, 10)
			t.TextWrapped = false
			t.FontFace = Font.new(RegionLayer.FONT.Family, Enum.FontWeight.Bold)
			t.TextColor3 = Color3.fromRGB(38, 34, 40)
			t.ZIndex = 3
			local s = Instance.new("UIStroke")
			s.Color = Color3.fromRGB(255, 248, 230)
			s.Thickness = 1.2
			s.Parent = t
			t.Parent = self.root
			l = { gui = t, stroke = s, name = spaced(r.name) }
			self._labels[n] = l
		end
		local h = rg.holder[n]
		if l.holder ~= h then
			l.holder = h
			local o = if h > 0 then st:get_owner(h) else nil
			l.gui.Text = if o ~= nil then "★ " .. l.name else l.name
			l.stroke.Color = if o ~= nil then o.color:Lerp(Color3.new(1, 1, 1), 0.55) else Color3.fromRGB(255, 248, 230)
		end
		local x, y = cam:map_to_screen(r.x + 0.5, r.y + 0.5)
		x, y = math.floor(x + 0.5), math.floor(y + 0.5)
		if x ~= l.x or y ~= l.y then
			l.x, l.y = x, y
			l.gui.Position = UDim2.fromOffset(x, y)
		end
		local ts = math.floor(px + 0.5)
		if ts ~= l.ts then
			l.ts = ts
			l.gui.TextSize = ts
		end
		local tt = (if h > 0 then 0.2 else 0.42) + fade * 0.6
		tt = math.min(1, math.floor(tt * 20 + 0.5) / 20)
		if tt ~= l.tt then
			l.tt = tt
			l.gui.TextTransparency = tt
			l.stroke.Transparency = math.min(1, tt + 0.25)
		end
	end
end

return RegionLayer
