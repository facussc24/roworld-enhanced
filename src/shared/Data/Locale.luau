--!strict
-- Textos de los avisos, los gestos y el Arsenal. El juego sale en ingles; el español queda escrito para cuando
-- se traduzca todo junto (Locale.set_lang lo prende en las pruebas).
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
}

local forced_lang: string? = nil

--- Detect current language ("es" or "en").
function Locale.lang(): "es" | "en"
	if forced_lang == "es" or forced_lang == "en" then
		return forced_lang :: any
	end
	-- El resto del juego esta en ingles: mezclar dos idiomas en la misma pantalla confunde mas.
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
