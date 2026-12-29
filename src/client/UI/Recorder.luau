--!nonstrict
-- CAMBIO PROPIO (2026-12-29): graba la partida en chico para repetirla al final (UI/Recap): un mapa de 160
-- casillas de ancho cada 5 s. Al juntar 120 cuadros se queda con uno de cada dos y graba la mitad de seguido:
-- nunca pasa de unos 3 MB y una partida larga entra igual.
--   Recorder.new() -> { bind(state), step(), frames = { {tick, grid, shares} }, w, h }
local UICtx = require("./UICtx")
local Defs = UICtx.core("Defs")

local Recorder = {}
Recorder.__index = Recorder
Recorder.W = 160
Recorder.MAX = 120
Recorder.EVERY = 50

function Recorder.new()
	return setmetatable({ frames = {}, w = 0, h = 0 }, Recorder)
end

function Recorder.bind(self, state: any, again: boolean?)
	self._state = state
	if again and #self.frames > 0 then
		return
	end
	self.frames = {}
	self._every = Recorder.EVERY
	self._next = -1
	if state ~= nil and state.map ~= nil then
		local W, H = state.map.W, state.map.N // state.map.W
		self.w = Recorder.W
		self.h = math.floor(Recorder.W * H / W + 0.5)
	end
end

function Recorder.capture(self)
	local st = self._state
	local w, h = self.w, self.h
	local W, H = st.map.W, st.map.N // st.map.W
	local owner = st.owner
	local grid = buffer.create(w * h * 2)
	local kx, ky = W / w, H / h
	local readi32, writeu16 = buffer.readi32, buffer.writeu16
	for y = 0, h - 1 do
		local row = math.floor((y + 0.5) * ky) * W
		for x = 0, w - 1 do
			writeu16(grid, (y * w + x) * 2, math.max(readi32(owner, (row + math.floor((x + 0.5) * kx)) * 4), 0))
		end
	end
	local me = st.local_owner or 0
	local mine, best = 0, 0
	for id, o in st.owners do
		if o.kind ~= Defs.KIND_TRIBE and o.alive then
			if id == me then
				mine = o.tiles
			elseif o.tiles > best then
				best = o.tiles
			end
		end
	end
	local land = math.max(st.map.contestable_count, 1)
	table.insert(self.frames, { tick = st.tick, grid = grid, mine = mine / land, best = best / land })
	if #self.frames >= Recorder.MAX then
		local keep = {}
		for i = 1, #self.frames, 2 do
			table.insert(keep, self.frames[i])
		end
		self.frames = keep
		self._every *= 2
	end
end

function Recorder.step(self)
	local st = self._state
	if st == nil or st.map == nil or st.phase ~= Defs.PHASE_PLAYING or st.owner == nil then
		return
	end
	if st.tick >= self._next then
		self._next = st.tick + self._every
		self:capture()
	end
end

return Recorder
