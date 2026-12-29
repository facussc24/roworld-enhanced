--!strict
-- CAMBIO PROPIO (2026-12-28): metas cortas de conquista para las primeras partidas de un jugador nuevo.
--
-- Por que: del embudo de RoWorld (202.158 jugadores nuevos), 66 de cada 100 atacan y solo 32 siguen a
-- los 3 minutos. Una partida simulada muestra el hueco: despues de la primera ciudad (0:45) pasaban de
-- 51 a 126 segundos sin poder construir nada. Cada meta paga oro para construir en el momento.
-- Reglas, por lo que se midio en otros juegos (docs/propuesta.md):
--   * toda meta es conquistar tierra, que es lo que hace ganar: las que distraen hacen jugar menos;
--   * ninguna obliga a esperar ni traba nada: las esperas le bajaron el tutorial a RoWorld;
--   * solo en partidas de una persona y en las primeras ROOKIE_MATCHES.
local EarlyGoals = {}

EarlyGoals.ROOKIE_MATCHES = 5
--- share: parte del mundo que hay que tener; gold: lo que paga.
EarlyGoals.GOALS = {
	{ share = 0.01, gold = 125000 },
	{ share = 0.022, gold = 125000 },
	{ share = 0.035, gold = 125000 },
	{ share = 0.05, gold = 250000 },
	{ share = 0.07, gold = 250000 },
}

--- True para un jugador con `matches_before` partidas anteriores a esta.
function EarlyGoals.applies(matches_before: number): boolean
	return matches_before < EarlyGoals.ROOKIE_MATCHES
end

--- Cuanto falta para la meta `i`, de 0 a 1, contando desde la anterior.
function EarlyGoals.progress(i: number, share: number): number
	local goal = EarlyGoals.GOALS[i]
	if goal == nil then
		return 1
	end
	local from = if i > 1 then EarlyGoals.GOALS[i - 1].share else 0
	return math.clamp((share - from) / (goal.share - from), 0, 1)
end

--- "1", "2.2": el porcentaje como se lee en la tarjeta.
function EarlyGoals.percent(share: number): string
	local text = string.format("%.1f", share * 100)
	return (string.gsub(text, "%.0$", ""))
end

return EarlyGoals
