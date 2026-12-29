--!strict
-- Tactical Pings & Collectible Emotes (DESIGN_PRINCIPLES.md).
--
-- * Tactical Pings resolve the lack of quick team communication (both mobile & desktop):
--   one tap (or hotkey G) places an animated pulsing ping on any map tile, scoped to allies/team
--   for combat directives ("attack", "defend", "nuke_warn") or global for diplomacy ("truce").
-- * Collectible Emotes are 100% cosmetic (zero pay-to-win): starter emotes are free for all
--   players, while rarer emotes are bought with Stars.
local IS_ROBLOX = typeof(game) == "Instance"
local Locale: any = if IS_ROBLOX
	then require((game :: any):GetService("ReplicatedStorage"):WaitForChild("Airfront").Data.Locale)
	else require("./Locale")

-- (los simbolos se probaron uno por uno: la letra del juego no dibuja ⛨ ⚑ ✦ ♛ ♔, salen como un cuadrado)
local Emotes = {}

export type PingDef = {
	kind: string,
	label: string,
	short: string,
	glyph: string,
	color: number, -- 0xRRGGBB
	scope: "team" | "all",
	hotkey: number, -- 1..4 when PingWheel is open
}

export type EmoteDef = {
	id: string,
	name: string,
	glyph: string,
	accent: number, -- 0xRRGGBB
	rarity: string,
	free: boolean,
}

Emotes.PINGS = {
	{
		kind = "attack",
		label = "ATTACK HERE!",
		short = "Attack",
		glyph = "⚔️",
		color = 0xEF4444,
		scope = "team",
		hotkey = 1,
	},
	{
		kind = "defend",
		label = "DEFEND!",
		short = "Defend",
		glyph = "🛡️",
		color = 0x3B82F6,
		scope = "team",
		hotkey = 2,
	},
	{
		kind = "nuke_warn",
		label = "NUKE WARNING!",
		short = "Nuke",
		glyph = "☢",
		color = 0xEAB308,
		scope = "team",
		hotkey = 3,
	},
	{
		kind = "truce",
		label = "TRUCE!",
		short = "Truce",
		glyph = "🤝",
		color = 0x22C55E,
		scope = "all",
		hotkey = 4,
	},
} :: { PingDef }

Emotes.LIST = {
	-- Starter emotes (always free for every commander)
	{ id = "emote_gg", name = "GG", glyph = "GG", accent = 0x38BDF8, rarity = "common", free = true },
	{ id = "emote_white_flag", name = "White Flag", glyph = "🏳️", accent = 0xE2E8F0, rarity = "common", free = true },
	{ id = "emote_salute", name = "Salute", glyph = "👋", accent = 0x60A5FA, rarity = "common", free = true },
	{ id = "emote_alert", name = "Watch out!", glyph = "!", accent = 0xFACC15, rarity = "common", free = true },
	-- Collectible cosmetic emotes (bought with Stars)
	{ id = "emote_skull", name = "Skull", glyph = "☠", accent = 0xEF4444, rarity = "rare", free = false },
	{ id = "emote_fire", name = "On Fire", glyph = "🔥", accent = 0xF97316, rarity = "rare", free = false },
	{ id = "emote_crown", name = "Golden Crown", glyph = "👑", accent = 0xFACC15, rarity = "epic", free = false },
	{ id = "emote_victory", name = "Emperor", glyph = "🏆", accent = 0xA855F7, rarity = "legendary", free = false },
} :: { EmoteDef }

local PING_BY_KIND: { [string]: PingDef } = {}
for _, p in Emotes.PINGS do
	PING_BY_KIND[p.kind] = p
end

local EMOTE_BY_ID: { [string]: EmoteDef } = {}
for _, e in Emotes.LIST do
	EMOTE_BY_ID[e.id] = e
end

function Emotes.ping(kind: any): PingDef?
	return if type(kind) == "string" then PING_BY_KIND[kind] else nil
end

function Emotes.emote(id: any): EmoteDef?
	return if type(id) == "string" then EMOTE_BY_ID[id] else nil
end

function Emotes.is_free(id: any): boolean
	local e = Emotes.emote(id)
	return e ~= nil and e.free == true
end

function Emotes.ping_label(kind: string): string
	local k = "ping_" .. kind
	local tr = Locale.t(k)
	if tr ~= k then
		return tr
	end
	local def = Emotes.ping(kind)
	return if def ~= nil then def.label else kind
end

function Emotes.ping_short(kind: string): string
	local k = "ping_" .. kind .. "_short"
	local tr = Locale.t(k)
	if tr ~= k then
		return tr
	end
	local def = Emotes.ping(kind)
	return if def ~= nil then def.short else kind
end

function Emotes.color3(hex: number): Color3
	return Color3.fromRGB((hex // 65536) % 256, (hex // 256) % 256, hex % 256)
end

return Emotes
