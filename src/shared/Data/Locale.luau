--!strict
-- Automatic Bilingual Localization (Spanish / English) for RoWorld Enhanced.
--
-- Detects the player's Roblox locale via LocalizationService.RobloxLocaleId ("es-*" -> Spanish,
-- everything else -> English), with a manual override hook for Studio testing (`Locale.set_lang`).
local IS_ROBLOX = typeof(game) == "Instance"

local Locale = {}

local STRINGS: { [string]: { es: string, en: string } } = {
	-- Tactical Pings
	ping_attack = { es = "¡ATACAR AQUÍ!", en = "ATTACK HERE!" },
	ping_attack_short = { es = "Atacar", en = "Attack" },
	ping_defend = { es = "¡DEFENDER!", en = "DEFEND!" },
	ping_defend_short = { es = "Defender", en = "Defend" },
	ping_nuke_warn = { es = "¡CUIDADO NUKE!", en = "NUKE WARNING!" },
	ping_nuke_warn_short = { es = "Nuke", en = "Nuke" },
	ping_truce = { es = "¡TREGUA!", en = "TRUCE!" },
	ping_truce_short = { es = "Tregua", en = "Truce" },

	-- PingWheel HUD
	pings_btn = { es = "◎ Pings [G]", en = "◎ Pings [G]" },
	pings_header = { es = "PINGS TÁCTICOS (1-4)", en = "TACTICAL PINGS (1-4)" },
	emotes_header = { es = "EMOTES RÁPIDOS", en = "QUICK EMOTES" },
	pings_tap_map = { es = "Tocá mapa: %s", en = "Tap map: %s" },
	close_esc = { es = "Cerrar [G / Esc]", en = "Close [G / Esc]" },

	-- Fair Play & Merit Crates
	fair_play_badge = { es = "JUEGO JUSTO · GRATIS PARA TODOS", en = "FAIR PLAY · FREE FOR ALL" },
	fair_play_unlocked = { es = "Gratis (Juego Justo)", en = "Free (Fair Play)" },
	merit_title = { es = "COFRE DE MÉRITO GRATIS", en = "FREE MERIT CRATE" },
	merit_progress = { es = "Mérito: %d / %d  ·  Semana: %d / %d", en = "Merit: %d / %d  ·  Week: %d / %d" },
	merit_open_btn = { es = "Abrir Cofre Gratis (%d)", en = "Open Free Crate (%d)" },
	merit_locked_btn = { es = "Ganá partidas para subir Mérito", en = "Win matches to earn Merit" },
	merit_notice = {
		es = "¡Cofre de Mérito ganado! Abrilo gratis en el Locker.",
		en = "Free Merit Crate earned! Open it in the Locker.",
	},
	merit_won_stars = { es = "¡Cofre de Mérito: +%d Stars!", en = "Merit Crate: +%d Stars!" },
	merit_won_item = { es = "¡Cofre de Mérito: %s (%s)!", en = "Merit Crate: %s (%s)!" },

	-- Daily Quests
	quests_btn = { es = "★ Misiones", en = "★ Quests" },
	quests_btn_ready = { es = "★ Misiones (%d!)", en = "★ Quests (%d!)" },
	quests_title = { es = "MISIONES DIARIAS", en = "DAILY QUESTS" },
	quests_sub = { es = "Reinician cada día (00:00 UTC) · Dan Stars y Mérito", en = "Resets daily (00:00 UTC) · Earns Stars & Merit" },
	quests_claim = { es = "Reclamar", en = "Claim" },
	quests_claimed = { es = "Reclamada", en = "Claimed" },
	quests_reward = { es = "+%d Stars · +%d Mérito", en = "+%d Stars · +%d Merit" },
	quest_conquests = { es = "Conquistá %d naciones", en = "Conquer %d nations" },
	quest_cities = { es = "Construí %d ciudades", en = "Build %d cities" },
	quest_ports = { es = "Construí %d puertos", en = "Build %d ports" },
	quest_pings = { es = "Enviá %d pings tácticos al equipo", en = "Send %d tactical team pings" },
	quest_survive = { es = "Sobreviví %d min en partida", en = "Survive %d min in a match" },
	quest_wins = { es = "Ganá %d partida", en = "Win %d match" },
	quest_nukes = { es = "Interceptá o lanzá %d nukes", en = "Intercept or launch %d nukes" },

	-- Timelapse & MVP
	timelapse_title = { es = "TIMELAPSE DE LA PARTIDA", en = "MATCH TIMELAPSE" },
	timelapse_play = { es = "▶ Play", en = "▶ Play" },
	timelapse_pause = { es = "❚❚ Pausa", en = "❚❚ Pause" },
	mvp_header = { es = "PREMIOS MVP", en = "MVP AWARDS" },
	mvp_conqueror = { es = "Mayor Conquistador", en = "Top Conqueror" },
	mvp_shield = { es = "Escudo SAM", en = "SAM Shield" },
	mvp_tycoon = { es = "Imperio más Rico", en = "Richest Empire" },
	mvp_dominance = { es = "Dominio Territorial", en = "Peak Territory" },

	-- Locker Tabs
	tab_skins = { es = "Skins", en = "Skins" },
	tab_flags = { es = "Banderas", en = "Flags" },
	tab_nuke_fx = { es = "Nuke FX", en = "Nuke FX" },
	tab_conquest_fx = { es = "Conquista", en = "Conquest" },
}

local forced_lang: string? = nil

--- Detect current language ("es" or "en").
function Locale.lang(): "es" | "en"
	if forced_lang == "es" or forced_lang == "en" then
		return forced_lang :: any
	end
	if IS_ROBLOX then
		local ok, loc = pcall(function()
			return game:GetService("LocalizationService").RobloxLocaleId
		end)
		if ok and type(loc) == "string" and string.sub(string.lower(loc), 1, 2) == "es" then
			return "es"
		end
	end
	return "en"
end

function Locale.set_lang(lang: ("es" | "en")?)
	forced_lang = lang
end

--- Translate key `k` with optional `string.format` arguments.
function Locale.t(k: string, ...: any): string
	local entry = STRINGS[k]
	if entry == nil then
		return k
	end
	local lang = Locale.lang()
	local raw = if lang == "es" then entry.es else entry.en
	if select("#", ...) > 0 then
		local ok, formatted = pcall(string.format, raw, ...)
		if ok then
			return formatted
		end
	end
	return raw
end

return Locale
