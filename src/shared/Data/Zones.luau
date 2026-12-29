--!strict
-- CAMBIO PROPIO (2026-12-29): el centro de la zona (Core/SimZone) de cada mapa, en partes del ancho y del
-- alto. Los de los mapas reales salieron de SimZone.area (el punto mas cercano a toda la tierra); los de los
-- inventados son el medio de la isla central (armador/mapas.js los imprime). Un mapa que no este, se calcula.
return {
	world = { x = 0.5350, y = 0.4500 },
	africa = { x = 0.5782, y = 0.3731 },
	asia = { x = 0.4538, y = 0.3830 },
	europe = { x = 0.6842, y = 0.5303 },
	mediterranean = { x = 0.3682, y = 0.5915 },
	middleeast = { x = 0.4837, y = 0.4785 },
	northamerica = { x = 0.5656, y = 0.3725 },
	oceania = { x = 0.4534, y = 0.5331 },
	southamerica = { x = 0.5142, y = 0.3908 },
	unitedstates = { x = 0.4491, y = 0.4096 },
	thering = { x = 0.471, y = 0.511 },
	eightrealms = { x = 0.517, y = 0.496 },
}
