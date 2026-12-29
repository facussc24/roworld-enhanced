--!strict
-- CAMBIO PROPIO (2026-12-28): el emblema de Conquistia, dibujado con cuadrados (sin imagen subida):
-- nueve casillas de tierra tomadas por distintos paises, con la del centro en oro (la zona de la corona).
-- Reemplaza al icono de RoWorld en el titulo y en el cartel de girar el telefono.
local W = require("./Widgets") :: any

local Emblem = {}

local TEAL, PLUM, IVORY, GOLD = 0x3FD9C2, 0x8A5A74, 0xF3EAD2, 0xFFD166
local TILES = { TEAL, TEAL, PLUM, TEAL, GOLD, PLUM, IVORY, IVORY, PLUM }

function Emblem.new(px: number): any
	local r = W.Control.new()
	r:set_min_size(Vector2.new(px, px))
	r:set_mouse_filter(W.MOUSE_IGNORE)
	for i, hex in TILES do
		local cx, cy = (i - 1) % 3, (i - 1) // 3
		local f = Instance.new("Frame")
		f.Name = "Tile" .. i
		f.BorderSizePixel = 0
		f.BackgroundColor3 = Color3.fromHex(string.format("%06X", hex))
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale((cx + 0.5) / 3, (cy + 0.5) / 3)
		f.Size = if i == 5 then UDim2.fromScale(0.36, 0.36) else UDim2.fromScale(0.29, 0.29)
		f.ZIndex = if i == 5 then 3 else 2
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.14, 0)
		c.Parent = f
		f.Parent = r.gui
		r:_part(f, "BackgroundTransparency", 1)
	end
	return r
end

return Emblem
