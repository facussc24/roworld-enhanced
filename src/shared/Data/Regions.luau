--!strict
-- CAMBIO PROPIO (2026-12-29): las regiones de cada mapa (Core/SimRegions). Una region junta naciones del
-- manifiesto del mapa por su nombre; cada casilla es de la region de la nacion mas cercana. Una nacion que
-- no este en la lista no crea region propia: sus casillas van con la vecina.
local R: { [string]: { { any } } } = {}

R.world = {
	{ "The Far North", "Alaska", "Yukon", "Nunavut", "Canada", "Quebec", "Greenland" },
	{ "North America", "California", "Texas", "United States", "Mexico" },
	{ "South America", "Colombia", "Venezuela", "Peru", "Brazil", "Argentina", "Patagonia" },
	{ "Europe", "Germany", "France", "United Kingdom", "Italy", "Spain", "Poland", "Ukraine", "Romania" },
	{ "Sahara", "Morocco", "Algeria", "Mali", "Egypt", "Sudan", "Nigeria", "Ghana" },
	{ "Southern Africa", "DR Congo", "Angola", "Tanzania", "Kenya", "Mozambique", "South Africa", "Madagascar", "Cameroon", "Ethiopia" },
	{ "Middle East", "Türkiye", "Iraq", "Iran", "Saudi Arabia", "Yemen", "Uzbekistan" },
	{ "Siberia", "Russia", "Siberia", "Yakutia", "Kamchatka" },
	{ "East Asia", "China", "Mongolia", "Japan", "South Korea", "Taiwan" },
	{ "South Asia", "India", "Pakistan", "Nepal", "Bangladesh", "Sri Lanka", "Myanmar", "Thailand", "Vietnam" },
	{ "Oceania", "Indonesia", "Malaysia", "Philippines", "Australia", "Western Australia" },
	{ "Antarctica", "West Antarctica", "Antarctica", "East Antarctica" },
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
