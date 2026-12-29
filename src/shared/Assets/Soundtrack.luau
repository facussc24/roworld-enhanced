-- CAMBIO PROPIO (2026-12-29): los sonidos de RoWorld son privados de su cuenta y no cargan en otra. Estos son de las
-- bibliotecas oficiales de la Creator Store: Roblox, ProSoundEffects y APMOfficial (musica). Elegidos por su
-- titulo y comprobado que cargan; falta escucharlos dentro de una partida.
return {
	credit = "Music: APM Music, via Roblox",
	tracks = {
		final_strategy = { id = "rbxassetid://1837951780", length = 222.85, title = "Final Strategy", pack = "APM Music" },
		strategy_underscore = { id = "rbxassetid://1837906099", length = 166.01, title = "Strategy - Underscore", pack = "APM Music" },
		moonlight = { id = "rbxassetid://9039974099", length = 141.95, title = "Moonlight", pack = "APM Music" },
		drums_of_war = { id = "rbxassetid://1838618449", length = 108.84, title = "Drums Of War", pack = "APM Music" },
		war_drums_north = { id = "rbxassetid://1843011412", length = 110.81, title = "War Drums Of The North", pack = "APM Music" },
		last_man_standing = { id = "rbxassetid://9045953947", length = 136.83, title = "Last Man Standing", pack = "APM Music" },
		victory_30 = { id = "rbxassetid://1837537928", length = 36.23, title = "Victory 30", pack = "APM Music" },
		accepting_defeat = { id = "rbxassetid://1848015442", length = 30.45, title = "Accepting Defeat", pack = "APM Music" },
	},
	moods = {
		title = { "final_strategy", "moonlight" },
		wait = { "strategy_underscore", "moonlight" },
		calm = { "strategy_underscore", "moonlight", "final_strategy" },
		war = { "drums_of_war", "war_drums_north", "last_man_standing" },
		victory = { "victory_30" },
		defeat = { "accepting_defeat" },
	},
}
