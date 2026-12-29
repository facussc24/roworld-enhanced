--!nonstrict
-- The playable maps for the UI: the replicated registry (Data/MapList)
-- joined with the uploaded thumbnails (Assets/MapThumbs, keyed by the source map folder name). Falls
-- back to the one built-in map when the registry is missing.
local RS = game:GetService("ReplicatedStorage")

local UIMaps = {}

UIMaps.DEFAULT_ID = "world"
--- The source manifests' featured_rank (the registry does not carry it).
UIMaps.FEATURED_RANK = { world = 1, europe = 2, northamerica = 3, southamerica = 4, asia = 5, africa = 6 }

local _entries: { any }? = nil
local _by_id: { [string]: any } = {}

--- Registry ids and thumbnail keys compare case- and punctuation-insensitively.
local function norm(id: string): string
	return string.lower((string.gsub(id, "[^%w]", "")))
end
UIMaps.norm = norm

local function find(folder: Instance?, name: string): any
	local m = folder and folder:FindFirstChild(name)
	if m and m:IsA("ModuleScript") then
		local ok, v = pcall(require, m)
		if ok then
			return v
		end
	end
	return nil
end

--- { {id, name, width, height, categories, featured_rank, thumb}, ... }
function UIMaps.entries(): { any }
	if _entries ~= nil then
		return _entries
	end
	local root = RS:FindFirstChild("Airfront")
	local list = find(root and root:FindFirstChild("Data"), "MapList")
	local thumbs = find(root and root:FindFirstChild("Assets"), "MapThumbs") or {}
	local tnorm = {}
	for k, v in thumbs do
		tnorm[norm(k)] = v
	end
	local out = {}
	local rows = if type(list) == "table" then (list.maps or list) else nil
	if type(rows) == "table" then
		for _, m in rows do
			if type(m) == "table" and m.id ~= nil then
				local e = {
					id = m.id,
					name = m.name or m.id,
					width = m.width,
					height = m.height,
					categories = m.categories or {},
					featured_rank = m.featured_rank or UIMaps.FEATURED_RANK[norm(m.id)],
					thumb = tnorm[norm(m.id)] or tnorm[norm(m.name or "")],
				}
				table.insert(out, e)
				_by_id[norm(m.id)] = e
			end
		end
	end
	if #out == 0 then
		local e = {
			id = UIMaps.DEFAULT_ID,
			name = "World",
			categories = { "featured", "world" },
			featured_rank = 1,
			thumb = tnorm.world,
		}
		table.insert(out, e)
		_by_id[norm(e.id)] = e
	end
	_entries = out
	return out
end

function UIMaps.get(id: string?): any
	UIMaps.entries()
	local key = id or UIMaps.DEFAULT_ID
	-- a public match's smaller build ("world@80") shows as its map
	key = string.match(key, "^(.-)@%d+$") or key
	return _by_id[norm(key)]
end

function UIMaps.name_of(id: string?): string
	local e = UIMaps.get(id)
	return if e then e.name else "World"
end

--- A valid map id for `id` (the default when unknown).
function UIMaps.valid(id: string?): string
	local e = UIMaps.get(id)
	if e then
		return e.id
	end
	local first = UIMaps.entries()[1]
	return if first then first.id else UIMaps.DEFAULT_ID
end

--- CAMBIO PROPIO (2026-12-28): la miniatura del mapa `e` en `img`. Se dibuja con nuestros
--- colores (Data/OwnMapThumbs), una sola vez por mapa; sin dibujo, la imagen subida.
local drawn: { [string]: any } = {}
local TINTS = { ["0"] = { 22, 59, 76 }, ["1"] = { 236, 231, 208 }, ["2"] = { 226, 180, 112 }, ["3"] = { 180, 192, 214 } }
function UIMaps.paint(img: ImageLabel, e: any)
	if e == nil then
		img.Image = ""
		return
	end
	if drawn[e.id] == nil then
		drawn[e.id] = false
		local root = RS:FindFirstChild("Airfront")
		local all = find(root and root:FindFirstChild("Data"), "OwnMapThumbs")
		local rows = if type(all) == "table" then all[e.id] else nil
		if rows ~= nil then
			local w, h = #rows[1], #rows
			local ok, made = pcall(function()
				local ei = game:GetService("AssetService"):CreateEditableImage({ Size = Vector2.new(w, h) })
				local px = buffer.create(w * h * 4)
				for y = 1, h do
					for x = 1, w do
						local c = TINTS[string.sub(rows[y], x, x)]
						local k = ((y - 1) * w + x - 1) * 4
						buffer.writeu8(px, k, c[1])
						buffer.writeu8(px, k + 1, c[2])
						buffer.writeu8(px, k + 2, c[3])
						buffer.writeu8(px, k + 3, 255)
					end
				end
				ei:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), px)
				return ei
			end)
			drawn[e.id] = if ok then made else false
		end
	end
	if drawn[e.id] then
		img.ImageContent = Content.fromObject(drawn[e.id])
	else
		img.Image = e.thumb or ""
	end
end

return UIMaps
