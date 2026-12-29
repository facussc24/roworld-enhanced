--!nonstrict
-- CAMBIO PROPIO (2026-12-29): el dibujo de las piezas nuevas de Conquistia (mejoras, regiones, titulares,
-- menu): papel de mapa claro sobre el juego oscuro. RoWorld usa vidrio oscuro para todo.
-- Todo en medidas logicas dentro de UICtx.canvas (su UIScale es la escala de la interfaz).
local UITheme = require("./UITheme")
local UICtx = require("./UICtx")

local Paint = {}
Paint.PAPER = Color3.fromRGB(246, 238, 218)
Paint.PAPER_2 = Color3.fromRGB(231, 219, 192)
Paint.INK = Color3.fromRGB(24, 34, 48)
Paint.INK_2 = Color3.fromRGB(86, 88, 92)
Paint.NIGHT = Color3.fromRGB(13, 24, 38)
Paint.TEAL = Color3.fromRGB(38, 176, 158)
Paint.GOLD = Color3.fromRGB(255, 196, 77)
Paint.CORAL = Color3.fromRGB(240, 98, 84)
Paint.BLUE = Color3.fromRGB(74, 134, 232)
Paint.PLUM = Color3.fromRGB(142, 92, 190)

--- El color de cada mejora (Data/Upgrades), el mismo en la carta y en su titular.
Paint.UPGRADE = {
	growth = Paint.TEAL, cap = Paint.BLUE, speed = Paint.CORAL, loss = Paint.PLUM, guard = Paint.BLUE,
	gold = Paint.GOLD, trade = Paint.TEAL, cost = Paint.CORAL, explore = Paint.PLUM,
}

function Paint.corner(p: Instance, r: number)
	UICtx.make("UICorner", { CornerRadius = UDim.new(0, r) }, p)
end

function Paint.box(parent: Instance?, x: number, y: number, w: number, h: number, col: Color3, r: number?, alpha: number?): Frame
	local f = UICtx.make("Frame", {
		BackgroundColor3 = col,
		BackgroundTransparency = 1 - (alpha or 1),
		BorderSizePixel = 0,
		AnchorPoint = Vector2.zero,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
	}, parent)
	if r ~= nil and r > 0 then
		Paint.corner(f, r)
	end
	return f
end

--- Sombra dura corrida hacia abajo: relieve de ficha, sin imagen.
function Paint.lift(f: GuiObject, r: number, drop: number)
	local s = UICtx.make("Frame", {
		Name = "Lift",
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(0, drop),
		Size = UDim2.fromScale(1, 1),
		ZIndex = f.ZIndex - 1,
	}, f)
	Paint.corner(s, r)
end

function Paint.text(parent: Instance?, str: string, x: number, y: number, w: number, h: number, size: number, col: Color3, weight: number?, align: any?): TextLabel
	return UICtx.make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.zero,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		Text = str,
		TextSize = size,
		TextColor3 = col,
		FontFace = UITheme.font(weight or 700),
		TextXAlignment = align or Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		TextWrapped = true,
	}, parent)
end

function Paint.icon(parent: Instance?, name: string, x: number, y: number, px: number, col: Color3): ImageLabel
	return UICtx.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.zero,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(px, px),
		Image = UITheme.icon(name) or "",
		ImageColor3 = col,
		ScaleType = Enum.ScaleType.Fit,
	}, parent)
end

--- El lienzo a la escala de hoy.
function Paint.fit(canvas: Frame)
	local s = canvas:FindFirstChild("Scale") :: UIScale?
	if s ~= nil and s.Scale ~= UITheme.scale then
		s.Scale = UITheme.scale
	end
end

return Paint
