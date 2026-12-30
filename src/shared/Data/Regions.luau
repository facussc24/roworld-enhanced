--!strict
-- CAMBIO PROPIO (2026-12-29): las regiones de cada mapa (Core/SimRegions). Una region junta naciones del
-- manifiesto del mapa por su nombre; cada casilla es de la region de la nacion mas cercana. Una nacion que
-- no este en la lista no crea region propia: sus casillas van con la vecina.
local R: { [string]: { { any } } } = {}

-- El mundo va por continentes, a pedido: "conquista Africa" se entiende solo (antes eran 12 zonas con nombres inventados).
-- Los pares { x, y } son puntos guia (parte del ancho y del alto) donde la nacion mas cercana daba mal: Centroamerica y el
-- Caribe, la costa norte de Africa, Somalia, los Urales, la peninsula antartica.
R.world = {
	{
		"North America", "Alaska", "Yukon", "Nunavut", "Canada", "Quebec", "Greenland", "California", "Texas", "United States", "Mexico",
		{ 0.2275, 0.415 }, { 0.2425, 0.438 }, { 0.25, 0.37 }, { 0.2725, 0.385 }, { 0.286, 0.388 }, { 0.4, 0.08 },
	},
	{
		"South America", "Colombia", "Venezuela", "Peru", "Brazil", "Argentina", "Patagonia",
		{ 0.2575, 0.462 },
	},
	{
		"Europe", "Germany", "France", "United Kingdom", "Italy", "Spain", "Poland", "Ukraine", "Romania", "Russia",
		{ 0.5015, 0.276 }, { 0.415, 0.128 }, { 0.625, 0.085 }, { 0.645, 0.068 }, { 0.6375, 0.04 }, { 0.531, 0.27 }, { 0.575, 0.234 }, { 0.515, 0.05 }, { 0.4525, 0.277 }, { 0.444, 0.274 }, { 0.5415, 0.258 },
	},
	{
		"Africa", "Morocco", "Algeria", "Mali", "Egypt", "Sudan", "Nigeria", "Ghana", "DR Congo", "Angola", "Tanzania", "Kenya", "Mozambique", "South Africa", "Madagascar", "Cameroon", "Ethiopia",
		{ 0.4525, 0.301 }, { 0.521, 0.322 }, { 0.469, 0.302 }, { 0.49, 0.303 }, { 0.556, 0.322 }, { 0.559, 0.36 }, { 0.5735, 0.398 }, { 0.5815, 0.417 }, { 0.6025, 0.438 },
	},
	{
		"Asia", "Türkiye", "Iraq", "Iran", "Saudi Arabia", "Yemen", "Uzbekistan", "Siberia", "Yakutia", "Kamchatka", "China", "Mongolia", "Japan", "South Korea", "Taiwan", "India", "Pakistan", "Nepal", "Bangladesh", "Sri Lanka", "Myanmar", "Thailand", "Vietnam",
		{ 0.675, 0.166 }, { 0.546, 0.275 }, { 0.5815, 0.262 }, { 0.575, 0.34 }, { 0.59, 0.41 }, { 0.6075, 0.4 }, { 0.75, 0.462 }, { 0.57, 0.318 }, { 0.5815, 0.375 }, { 0.665, 0.102 },
	},
	{
		"Oceania", "Indonesia", "Malaysia", "Philippines", "Australia", "Western Australia",
		{ 0.737, 0.468 }, { 0.744, 0.48 },
	},
	{
		"Antarctica", "West Antarctica", "Antarctica", "East Antarctica",
		{ 0.285, 0.89 }, { 0.28, 0.87 }, { 0.3025, 0.848 }, { 0.31, 0.96 }, { 0.34, 0.93 }, { 0.35, 0.975 }, { 0.645, 0.872 }, { 0.26, 0.9 },
	},
}
R.africa = {
	{ "Maghreb", "Morocco", "Algeria", "Tunisia", "Libya" },
	{ "Nile", "Egypt", "Sudan", "Eritrea" },
	{ "Sahel", "Mauritania", "Mali", "Senegal", "Burkina Faso", "Chad" },
	{ "Gulf of Guinea", "Nigeria", "Ghana", "Ivory Coast", "Guinea", "Benin", "Cameroon", "Liberia", "Sierra Leone", "Guinea-Bissau" },
	{ "Horn", "Ethiopia", "Somalia", "Djibouti", "Kenya", "South Sudan", "Uganda" },
	{ "Congo Basin", "DR Congo", "Congo", "Gabon", "Central African Republic", "Equatorial Guinea", "Rwanda" },
	{ "Savanna", "Tanzania", "Zambia", "Malawi", "Mozambique", "Angola", "Madagascar" },
	{ "The Cape", "South Africa", "Namibia", "Botswana", "Zimbabwe", "Lesotho", "Eswatini" },
}
R.asia = {
	{ "Arabia", "Saudi Arabia", "Yemen", "United Arab Emirates", "Jordan", "Syria", "Iraq", "Türkiye" },
	{ "Persia", "Iran", "Afghanistan", "Pakistan", "Azerbaijan", "Turkmenistan" },
	{ "The Steppe", "Uzbekistan", "Kyrgyzstan", "Tajikistan", "West Kazakhstan", "Karaganda", "Pavlodar", "North Kazakhstan", "Aktobe", "Chelyabinsk" },
	{ "West Siberia", "Khanty-Mansi Autonomous Okrug", "Tomsk", "Krasnoyarsk Krai", "Altai Republic" },
	{ "Far East", "Irkutsk", "Sakha Republic", "Amur", "Khabarovsk Krai", "Zabaykalsky Krai", "Primorsky Krai" },
	{ "Mongolia", "Övörkhangai", "Khentii", "Zavkhan", "Inner Mongolia", "Xinjiang" },
	{ "East Asia", "Shaanxi", "Qinghai", "Sichuan", "Hunan", "Jiangsu", "Taiwan", "South Korea", "North Korea", "Japan" },
	{ "India", "Nepal", "Bangladesh", "Bhutan", "Sri Lanka", "Maharashtra", "Himachal Pradesh", "Chhattisgarh" },
	{ "Southeast Asia", "Myanmar", "Thailand", "Vietnam", "Cambodia", "Philippines", "Malaysia", "Papua", "East Nusa Tenggara", "West Sumatra", "Central Java", "Central Sulawesi", "Aceh" },
}
R.europe = {
	{ "The Isles", "United Kingdom", "Ireland", "Iceland" },
	{ "Iberia", "Spain", "Portugal" },
	{ "Western Europe", "France", "Belgium", "Netherlands", "Switzerland" },
	{ "Central Europe", "Germany", "Poland", "Czechia", "Austria", "Slovakia", "Hungary", "Denmark" },
	{ "Balkans", "Italy", "Croatia", "Bosnia and Herzegovina", "Serbia", "North Macedonia", "Greece", "Bulgaria", "Romania" },
	{ "Nordics", "Sweden", "Norway", "Finland", "Murmansk" },
	{ "The Marshes", "Belarus", "Lithuania", "Latvia", "Ukraine", "Moldova", "Bryansk" },
	{ "The Volga", "Kostroma", "Volgograd", "Tula", "Arkhangelsk", "Novgorod", "Republic of Mordovia", "Karelia", "Belgorod", "Yaroslavl" },
	{ "Black Sea", "Türkiye", "Syria", "Georgia", "Krasnodar Krai", "Stavropol Krai" },
}
R.mediterranean = {
	{ "Iberia", "Spain", "Portugal", "Asturias", "Cádiz", "Barcelona", "Navarre", "Alicante" },
	{ "Provence", "France", "Var", "Haute-Savoie" },
	{ "Italy", "Italy", "Cagliari", "Salerno", "Palermo" },
	{ "Balkans", "Romania", "Serbia", "Croatia", "Bosnia and Herzegovina", "Montenegro", "Bulgaria", "Greece", "Albania", "North Macedonia" },
	{ "Anatolia", "Türkiye", "Rize", "Aydın", "Kocaeli", "Mersin", "Ordu", "Mardin" },
	{ "Levant", "Syria", "Jordan", "Lebanon", "South Sinai" },
	{ "Egypt", "Egypt", "Matrouh" },
	{ "Libya", "Libya", "Ajdabiya", "Marj", "Sirte", "Ghadames" },
	{ "Maghreb", "Algeria", "Morocco", "Tunisia", "Ghardaïa", "Béchar", "Tlemcen", "Skikda" },
}
R.middleeast = {
	{ "Anatolia", "Türkiye", "Çanakkale", "Antalya", "Erzurum", "Malatya", "Bolu", "Mersin", "Aydın", "Mardin" },
	{ "Levant", "Syria", "Jordan", "Lebanon", "Tabuk", "South Sinai" },
	{ "The Nile", "Egypt", "Beheira", "Aswan", "Matrouh", "Red Sea" },
	{ "Nubia", "Sudan", "River Nile", "Northern State", "Sennar", "Eritrea" },
	{ "Mesopotamia", "Iraq", "Kuwait", "Ilam", "West Azerbaijan" },
	{ "Arabia", "Saudi Arabia", "Ha'il", "'Asir" },
	{ "Pearl Coast", "Yemen", "Oman", "United Arab Emirates", "Qatar", "Najran" },
	{ "Persia", "Iran", "Ardabil", "Markazi", "Semnan", "Chaharmahal and Bakhtiari", "Bushehr" },
	{ "Khorasan", "Sistan and Baluchestan", "North Khorasan", "Razavi Khorasan", "South Khorasan", "Hormozgan", "Kerman" },
}
R.northamerica = {
	{ "The Arctic", "Alaska", "Yukon", "Northwest Territories", "Nunavut" },
	{ "Western Canada", "Alberta", "Saskatchewan", "Manitoba", "British Columbia" },
	{ "Eastern Canada", "Quebec", "Ontario", "Newfoundland and Labrador", "Nova Scotia" },
	{ "West Coast", "California", "Washington", "Oregon", "Idaho", "Utah", "Arizona" },
	{ "Great Plains", "Montana", "Nebraska", "North Dakota", "Colorado", "Wyoming", "Oklahoma", "Texas", "New Mexico" },
	{ "Great Lakes", "Michigan", "Minnesota", "Iowa", "Missouri", "Kentucky" },
	{ "East Coast", "Georgia", "Virginia", "New Hampshire", "Florida", "Louisiana", "Arkansas" },
	{ "Mexico", "Baja California", "Baja California Sur", "Michoacán", "Nuevo León", "Chihuahua", "Durango", "Oaxaca" },
	{ "Caribbean", "Guatemala", "Cuba", "Dominican Republic", "Nicaragua", "Panama", "Yucatán" },
}
R.oceania = {
	{ "Spice Islands", "Indonesia", "Malaysia", "Sabah", "East Java", "West Sulawesi", "West Kalimantan", "Lampung", "Aceh", "Gorontalo", "East Kalimantan", "South Kalimantan", "Timor-Leste" },
	{ "New Guinea", "Papua New Guinea", "West Papua", "Papua" },
	{ "Top End", "Northern Territory", "Kimberley", "Top End", "Gulf Country" },
	{ "The Outback", "Great Victoria Desert", "Great Sandy Desert", "Gibson Desert", "South Australia" },
	{ "West Coast", "Western Australia", "Wheatbelt", "Gascoyne", "Goldfields", "Pilbara" },
	{ "Queensland", "Queensland", "Cape York", "Channel Country" },
	{ "The Southeast", "New South Wales", "Victoria", "Tasmania", "New England", "Eyre Peninsula" },
	{ "New Zealand", "New Zealand", "Southland", "Northland", "Hawke's Bay", "West Coast" },
}
R.southamerica = {
	{ "Caribbean Coast", "La Guajira", "Guárico State", "Chocó", "Guyana", "Suriname", "Guainía" },
	{ "The Andes", "Ecuador", "Apurímac", "La Libertad", "Potosí" },
	{ "Amazon", "Amazonas", "Acre", "Loreto", "Pará", "Amapá", "Beni" },
	{ "The Northeast", "Alagoas", "Tocantins", "Maranhão", "Bahia", "Ceará" },
	{ "The Highlands", "Mato Grosso", "Goiás", "Mato Grosso do Sul", "Rio de Janeiro", "Paraná" },
	{ "Pampas", "Uruguay", "La Pampa", "Buenos Aires", "Santa Fe", "La Rioja", "Paraguay", "Salta" },
	{ "Patagonia", "Chile", "Tierra del Fuego", "Chubut" },
}
R.unitedstates = {
	{ "Pacific Coast", "Washington", "Oregon", "California", "Nevada" },
	{ "Rockies", "Montana", "Idaho", "Wyoming", "Utah", "Colorado" },
	{ "Southwest", "Arizona", "New Mexico", "Texas", "Oklahoma" },
	{ "Great Plains", "North Dakota", "South Dakota", "Nebraska", "Kansas", "Minnesota", "Iowa", "Missouri" },
	{ "Great Lakes", "Michigan", "Wisconsin", "Illinois", "Indiana", "Ohio" },
	{ "Deep South", "Mississippi", "Alabama", "Georgia", "Louisiana", "Arkansas", "Florida", "Tennessee" },
	{ "Atlantic", "South Carolina", "North Carolina", "Virginia", "West Virginia", "Maryland", "Kentucky" },
	{ "Northeast", "Maine", "New York", "New Jersey", "Pennsylvania", "New Hampshire", "Vermont" },
}
R.thering = {
	{ "Northreach", "Cindral", "Solmere", "Zephyra", "Greywater", "Marrowen" },
	{ "Dawnshore", "Jorvast", "Wystan", "Umberfell" },
	{ "Eastmarch", "Brennok", "Pellan", "Galdora", "Ardenfall" },
	{ "Ember Coast", "Hollin", "Lumora", "Ysmar", "Duskhollow", "Emberlyn" },
	{ "Southfall", "Dovaria", "Valdris", "Frostmark", "Ilvane" },
	{ "Mistvale", "Fenmoor", "Nerith", "Tarvos" },
	{ "Westhold", "Aurelia", "Kestria", "Quorra", "Bellmar" },
	{ "High Crown", "Eskeland", "Corvane", "Highmere", "Ironvale" },
}
-- los ocho reinos y la isla del centro: puntos fijos (partes del ancho y del alto), las islas ya vienen separadas
R.eightrealms = {
	{ "Sunmere", { 0.80, 0.37 } },
	{ "Glasspeak", { 0.65, 0.14 } },
	{ "Thornwick", { 0.40, 0.15 } },
	{ "Oakhaven", { 0.19, 0.35 } },
	{ "Redmoor", { 0.18, 0.64 } },
	{ "Salt Isles", { 0.36, 0.85 } },
	{ "Ashford", { 0.62, 0.85 } },
	{ "Stormhold", { 0.82, 0.68 } },
	{ "The Heart", { 0.517, 0.496 } },
}
return R
