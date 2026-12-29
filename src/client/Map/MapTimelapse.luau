--!native
-- Match Map Timelapse Recorder & MVP Stats Tracker (ROADMAP.md).
--
-- Records lightweight downsampled (128 x 64) snapshots of `state.owner` every SAMPLE_S seconds
-- during a match (16 KB/frame, capped at MAX_FRAMES = 150 -> <= 2.4 MB RAM, freed on unbind).
-- Also computes post-match MVP awards (Top Conqueror, SAM Shield, Richest Empire, Peak Territory)
-- without altering gameplay or the flat original map.
local RS = game:GetService("ReplicatedStorage")
local Airfront = RS:WaitForChild("Airfront")
local Defs = require(Airfront:WaitForChild("Core"):WaitForChild("Defs")) :: any
local Locale = require(Airfront:WaitForChild("Data"):WaitForChild("Locale")) :: any
local MapSurface = require(script.Parent:WaitForChild("MapSurface")) :: any
local FrameClock = require(script.Parent:WaitForChild("FrameClock")) :: any

local readi32 = buffer.readi32
local readu8 = buffer.readu8
local writeu16 = buffer.writeu16
local readu16 = buffer.readu16
local writeu32 = buffer.writeu32

local MapTimelapse = {}
MapTimelapse.__index = MapTimelapse

MapTimelapse.TW = 128
MapTimelapse.TH = 64
MapTimelapse.SAMPLE_S = 8.0
MapTimelapse.MAX_FRAMES = 150

export type MvpCard = {
	title: string,
	name: string,
	value: string,
	color: Color3,
}

local function fmt_short(n: number): string
	if n >= 1_000_000 then
		return string.format("%.1fM", n / 1_000_000)
	elseif n >= 1_000 then
		return string.format("%.1fK", n / 1_000)
	end
	return tostring(math.floor(n))
end

function MapTimelapse.new(_parent: Instance, view: any)
	local self = setmetatable({}, MapTimelapse) :: any
	self.view = view
	self._state = nil :: any
	self._conns = {} :: { any }
	self._frames = {} :: { buffer }
	self._frame_times = {} :: { number }
	self._terrain_rgba = nil :: buffer?
	self._sample_map = nil :: { number }? -- downsampled index -> full map tile index
	self._owner_rgb = {} :: { [number]: { number } }
	self._owner_name = {} :: { [number]: string }
	self._conquests = {} :: { [number]: number }
	self._peak_gold = {} :: { [number]: number }
	self._peak_tiles = {} :: { [number]: number }
	self._sam_intercepts = 0
	self._land_total = 1
	self._next_sample = 0.0
	self._started_at = 0.0
	return self
end

function MapTimelapse.bind(self: any, state: any)
	self:unbind()
	if state == nil then
		return
	end
	self._state = state
	self._started_at = FrameClock.now()
	self._next_sample = self._started_at + 1.0
	self:_build_base(state)

	if state.conquest then
		table.insert(
			self._conns,
			state.conquest:Connect(function(by: number, _victim: number, _gold: number)
				if by > 0 then
					self._conquests[by] = (self._conquests[by] or 0) + 1
				end
			end)
		)
	end
	if state.nuke_detonated then
		table.insert(
			self._conns,
			state.nuke_detonated:Connect(function(_uid: number, _kind: number, _tile: number, radius: number)
				if radius == 0 then
					self._sam_intercepts += 1
				end
			end)
		)
	end
	if state.game_over then
		table.insert(
			self._conns,
			state.game_over:Connect(function()
				self:capture_now()
			end)
		)
	end
end

function MapTimelapse.unbind(self: any)
	for _, c in self._conns do
		c:Disconnect()
	end
	table.clear(self._conns)
	self._state = nil
	table.clear(self._frames)
	table.clear(self._frame_times)
	table.clear(self._owner_rgb)
	table.clear(self._owner_name)
	table.clear(self._conquests)
	table.clear(self._peak_gold)
	table.clear(self._peak_tiles)
	self._sam_intercepts = 0
	self._terrain_rgba = nil
	self._sample_map = nil
end

function MapTimelapse.destroy(self: any)
	self:unbind()
end

--- Precompute the 128 x 64 flat RoWorld base terrain buffer once when the map binds.
function MapTimelapse._build_base(self: any, st: any)
	local map = st.map
	if map == nil then
		return
	end
	local W, H = map.W or Defs.W, map.H or Defs.H
	local tb: buffer? = map.tile_bytes
	local TW, TH = MapTimelapse.TW, MapTimelapse.TH
	local count = TW * TH
	local idx_map = table.create(count)
	local base = buffer.create(count * 4)
	local land_n = 0

	for y = 0, TH - 1 do
		local sy = math.min(H - 1, math.floor((y + 0.5) * H / TH))
		for x = 0, TW - 1 do
			local sx = math.min(W - 1, math.floor((x + 0.5) * W / TW))
			local tile = sy * W + sx
			local di = y * TW + x
			idx_map[di + 1] = tile
			local rgba = if tb ~= nil then MapSurface.terrain_pixel(readu8(tb, tile)) else 0xFFB58547
			if tb ~= nil and readu8(tb, tile) >= 128 then
				land_n += 1
			end
			writeu32(base, di * 4, rgba)
		end
	end
	self._sample_map = idx_map
	self._terrain_rgba = base
	self._land_total =
		math.max(1, tonumber(map.contestable_count) or tonumber(map.land_count) or (land_n * (W * H / count)))
end

--- Rebuild base terrain & reset frames when snapshot_loaded switches the map.
function MapTimelapse.on_snapshot(self: any)
	local st = self._state
	if st == nil then
		return
	end
	table.clear(self._frames)
	table.clear(self._frame_times)
	table.clear(self._owner_rgb)
	self._started_at = FrameClock.now()
	self._next_sample = self._started_at
	self:_build_base(st)
end

--- Capture one downsampled owner frame + update live MVP peaks.
function MapTimelapse.capture_now(self: any)
	local st = self._state
	local idx_map = self._sample_map
	if st == nil or idx_map == nil or st.owner == nil then
		return
	end
	-- Do not record title attract-mode worlds endlessly once full
	if #self._frames >= MapTimelapse.MAX_FRAMES then
		return
	end
	local owners = st.owners
	if type(owners) == "table" then
		for id, o in owners do
			if o.name ~= "" then
				self._owner_name[id] = o.name
			end
			if typeof(o.color) == "Color3" then
				local c = o.color
				local rgb = self._owner_rgb[id]
				local r8, g8, b8 = math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5)
				if rgb == nil then
					self._owner_rgb[id] = { r8, g8, b8 }
				else
					rgb[1], rgb[2], rgb[3] = r8, g8, b8
				end
			end
			if (o.gold or 0) > (self._peak_gold[id] or 0) then
				self._peak_gold[id] = o.gold
			end
			if (o.tiles or 0) > (self._peak_tiles[id] or 0) then
				self._peak_tiles[id] = o.tiles
			end
		end
	end

	local TW, TH = MapTimelapse.TW, MapTimelapse.TH
	local n = TW * TH
	local frame = buffer.create(n * 2)
	local owner_buf = st.owner
	local buf_len = buffer.len(owner_buf)
	for i = 0, n - 1 do
		local tile = idx_map[i + 1]
		local off = tile * 4
		local oid = if off >= 0 and off + 4 <= buf_len then readi32(owner_buf, off) else 0
		writeu16(frame, i * 2, math.clamp(oid, 0, 65535))
	end
	table.insert(self._frames, frame)
	table.insert(self._frame_times, math.max(0, FrameClock.now() - self._started_at))
end

function MapTimelapse.tick(self: any, _dt: number)
	local st = self._state
	if
		st == nil
		or st.phase ~= Defs.PHASE_PLAYING
		or (self.view ~= nil and type(self.view.is_attract) == "function" and self.view:is_attract())
	then
		return
	end
	local now = FrameClock.now()
	if now >= self._next_sample then
		self._next_sample = now + MapTimelapse.SAMPLE_S
		self:capture_now()
	end
end

function MapTimelapse.frame_count(self: any): number
	return #self._frames
end

--- Render recorded frame `idx` (1..#frames) into `out_buf` (TW * TH * 4 RGBA8 bytes) using exact
--- RoWorld flat territory colors + crisp 1px darkened borders.
function MapTimelapse.render_frame(self: any, idx: number, out_buf: buffer): boolean
	local frame = self._frames[idx]
	local base = self._terrain_rgba
	if frame == nil or base == nil then
		return false
	end
	local TW, TH = MapTimelapse.TW, MapTimelapse.TH
	local palette = self._owner_rgb
	local alpha = 150 / 255
	local inv_a = 1 - alpha

	for y = 0, TH - 1 do
		for x = 0, TW - 1 do
			local i = y * TW + x
			local oid = readu16(frame, i * 2)
			local off = i * 4
			if oid == 0 then
				writeu32(out_buf, off, buffer.readu32(base, off))
			else
				local col = palette[oid]
				if col == nil then
					writeu32(out_buf, off, buffer.readu32(base, off))
				else
					local is_border = x == 0
						or x == TW - 1
						or y == 0
						or y == TH - 1
						or readu16(frame, (i - 1) * 2) ~= oid
						or readu16(frame, (i + 1) * 2) ~= oid
						or readu16(frame, (i - TW) * 2) ~= oid
						or readu16(frame, (i + TW) * 2) ~= oid
					local r, g, b
					if is_border then
						r = math.floor(col[1] * 0.78)
						g = math.floor(col[2] * 0.78)
						b = math.floor(col[3] * 0.78)
					else
						local br = readu8(base, off)
						local bg = readu8(base, off + 1)
						local bb = readu8(base, off + 2)
						r = math.floor(br * inv_a + col[1] * alpha)
						g = math.floor(bg * inv_a + col[2] * alpha)
						b = math.floor(bb * inv_a + col[3] * alpha)
					end
					writeu32(out_buf, off, r + g * 256 + b * 65536 + 4278190080)
				end
			end
		end
	end
	return true
end

--- Compute post-match MVP Award cards for GameOver.
function MapTimelapse.compute_mvps(self: any): { MvpCard }
	local out: { MvpCard } = {}
	local function rgb_of(id: number): Color3
		local c = self._owner_rgb[id]
		return if c ~= nil then Color3.fromRGB(c[1], c[2], c[3]) else Color3.fromRGB(250, 204, 21)
	end
	local function name_of(id: number): string
		return self._owner_name[id] or ("Nation #" .. tostring(id))
	end

	-- 1) Top Conqueror
	local best_c, best_cv = 0, 0
	for id, n in self._conquests do
		if n > best_cv then
			best_c, best_cv = id, n
		end
	end
	if best_c > 0 then
		table.insert(out, {
			title = Locale.t("mvp_conqueror"),
			name = name_of(best_c),
			value = tostring(best_cv) .. "x",
			color = rgb_of(best_c),
		})
	end

	-- 2) Richest Empire
	local best_g, best_gv = 0, 0
	for id, g in self._peak_gold do
		if g > best_gv then
			best_g, best_gv = id, g
		end
	end
	if best_g > 0 and best_gv >= 1000 then
		table.insert(out, {
			title = Locale.t("mvp_tycoon"),
			name = name_of(best_g),
			value = fmt_short(best_gv),
			color = rgb_of(best_g),
		})
	end

	-- 3) Peak Territory
	local best_t, best_tv = 0, 0
	for id, t in self._peak_tiles do
		if t > best_tv then
			best_t, best_tv = id, t
		end
	end
	if best_t > 0 and best_tv > 0 then
		local pct = math.min(100, best_tv / math.max(1, self._land_total) * 100)
		table.insert(out, {
			title = Locale.t("mvp_dominance"),
			name = name_of(best_t),
			value = string.format("%.1f%%", pct),
			color = rgb_of(best_t),
		})
	end

	-- 4) SAM Shield (match-wide interceptions when nukes flew)
	if self._sam_intercepts > 0 then
		table.insert(out, {
			title = Locale.t("mvp_shield"),
			name = "SAM Defense",
			value = tostring(self._sam_intercepts) .. " ☢",
			color = Color3.fromRGB(34, 197, 94),
		})
	end

	return out
end

return MapTimelapse
