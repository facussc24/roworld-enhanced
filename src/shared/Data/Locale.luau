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
	close_esc = { es = "Cerrar [G / X]", en = "Close [G / X]" },

	-- Fair Play & Free Crates (Crate Shards / Fragmentos de Cofre)
	fair_play_badge = { es = "JUEGO JUSTO · GRATIS PARA TODOS", en = "FAIR PLAY · FREE FOR ALL" },
	fair_play_unlocked = { es = "Gratis (Juego Justo)", en = "Free (Fair Play)" },
	merit_title = { es = "COFRE GRATIS (FRAGMENTOS)", en = "FREE CRATE (SHARDS)" },
	merit_progress = {
		es = "Fragmentos de Cofre: %d / %d  ·  Semana: %d / %d",
		en = "Crate Shards: %d / %d  ·  Week: %d / %d",
	},
	merit_open_btn = { es = "Abrir Cofre Gratis (%d)", en = "Open Free Crate (%d)" },
	merit_locked_btn = { es = "Juntá 100 Fragmentos jugando", en = "Earn 100 Shards by playing" },
	merit_notice = {
		es = "¡Cofre Gratis desbloqueado! (100/100 Fragmentos) Abrilo en el Locker.",
		en = "Free Crate unlocked! (100/100 Shards) Open it in the Locker.",
	},
	merit_won_stars = { es = "¡Cofre Gratis: +%d Stars!", en = "Free Crate: +%d Stars!" },
	merit_won_item = { es = "¡Cofre Gratis: %s (%s)!", en = "Free Crate: %s (%s)!" },
	locker_free_only_note = {
		es = "Juntá Stars o 100 Fragmentos jugando para abrir Cofres",
		en = "Earn Stars or 100 Shards by playing to open Crates",
	},
	star_crate_btn = { es = "Cofre Cosmético · %s ★", en = "Cosmetic Crate · %s ★" },
	merit_err_none = { es = "Todavía no tenés un Cofre Gratis listo.", en = "No Free Crate ready yet." },

	-- Daily Quests
	quests_btn = { es = "★ Misiones", en = "★ Quests" },
	quests_btn_ready = { es = "★ Misiones (%d!)", en = "★ Quests (%d!)" },
	quests_title = { es = "MISIONES DIARIAS", en = "DAILY QUESTS" },
	quests_sub = {
		es = "Reinician cada día (00:00 UTC) · Dan Stars y Fragmentos de Cofre",
		en = "Resets daily (00:00 UTC) · Earns Stars & Crate Shards",
	},
	quests_claim = { es = "Reclamar", en = "Claim" },
	quests_claimed = { es = "Reclamada", en = "Claimed" },
	quests_reward = { es = "+%d Stars · +%d Fragmentos", en = "+%d Stars · +%d Shards" },
	quest_claimed_toast = { es = "+%d Stars · +%d Fragmentos de Cofre!", en = "+%d Stars · +%d Crate Shards!" },
	quest_conquests = { es = "Conquistá %d naciones", en = "Conquer %d nations" },
	quest_cities = { es = "Construí %d ciudades", en = "Build %d cities" },
	quest_ports = { es = "Construí %d puertos", en = "Build %d ports" },
	quest_pings = { es = "Enviá %d pings tácticos al equipo", en = "Send %d tactical team pings" },
	quest_survive = { es = "Sobreviví %d min en partida", en = "Survive %d min in a match" },
	quest_wins = { es = "Ganá %d partida", en = "Win %d match" },
	quest_nukes = { es = "Interceptá o lanzá %d nukes", en = "Intercept or launch %d nukes" },
	quest_bounties = { es = "Cobrá o sobreviví %d Bounty", en = "Claim or survive %d Bounty" },

	-- 7-Day Daily Login Streak
	streak_title = { es = "RACHA DIARIA (7 DÍAS)", en = "7-DAY LOGIN STREAK" },
	streak_claim_btn = { es = "Cobrar Día %d", en = "Claim Day %d" },
	streak_claimed_today = { es = "✓ Cobrado hoy", en = "✓ Claimed today" },
	streak_day_prefix = { es = "D%d", en = "D%d" },
	streak_claimed_stars = {
		es = "¡Racha Día %d: +%d Stars!",
		en = "Day %d Streak: +%d Stars!",
	},
	streak_claimed_full = {
		es = "¡Racha Día %d: +%d Stars · +%d Fragmentos de Cofre!",
		en = "Day %d Streak: +%d Stars · +%d Crate Shards!",
	},

	-- Bounty System (Anti-Snowball)
	bounty_lvl_1 = { es = "Amenaza", en = "Threat" },
	bounty_lvl_2 = { es = "Tirano", en = "Tyrant" },
	bounty_lvl_3 = { es = "Emperador Objetivo", en = "Target Emperor" },
	bounty_traitor = { es = "Traidor", en = "Traitor" },
	bounty_chip = { es = "◎ BOUNTY", en = "◎ BOUNTY" },
	bounty_traitor_chip = { es = "◎ TRAIDOR", en = "◎ TRAITOR" },
	bounty_row_label = { es = "Bounty", en = "Bounty" },
	bounty_coalition = { es = "Coalición", en = "Coalition" },
	bounty_active_leader = {
		es = "¡RECOMPENSA ACTIVA! Nv.%d (%s) sobre %s · %s Oro",
		en = "BOUNTY ACTIVE! Lv.%d (%s) on %s · %s Gold",
	},
	bounty_active_traitor = {
		es = "¡RECOMPENSA ACTIVA! Traidor %s (90s) · %s Oro",
		en = "BOUNTY ACTIVE! Traitor %s (90s) · %s Gold",
	},
	bounty_claimed_you = {
		es = "¡RECOMPENSA COBRADA! Derrocaste a %s (+%s Oro · +%d Stars)",
		en = "BOUNTY CLAIMED! Toppled %s (+%s Gold · +%d Stars)",
	},
	bounty_claimed_other = {
		es = "¡RECOMPENSA COBRADA! %s fue derrocado por %s (%s Oro)",
		en = "BOUNTY CLAIMED! %s toppled by %s (%s Gold)",
	},
	bounty_survived_you = {
		es = "¡REY INTOCABLE! Sobreviviste la cacería (+%s Oro · +600 Stars)",
		en = "UNTOUCHABLE KING! Survived the hunt (+%s Gold · +600 Stars)",
	},
	bounty_survived_other = {
		es = "¡REY INTOCABLE! %s sobrevivió la cacería (+%s Oro)",
		en = "UNTOUCHABLE KING! %s survived the hunt (+%s Gold)",
	},

	-- Timelapse & MVP
	timelapse_btn = { es = "▶ Timelapse y MVP", en = "▶ Timelapse & MVP" },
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
	tab_emotes = { es = "Emotes", en = "Emotes" },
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
