-- Partidas completas con la configuracion publica, en cola y de fondo. Pegar entero en execute_luau (Edit, timeout 60).
-- Despues:  _G.encolar("nombre", {201,202}, { zone = "sink" })   y   return _G.ver()   para mirar como van.
-- Las medidas y la regla de decision estan en docs/como-medimos.md.
local Core = game.ReplicatedStorage.Airfront.Core
local Defs, WorldMap, Sim, Ev = require(Core.Defs), require(Core.WorldMap), require(Core.Sim), require(Core.Ev)
_G.res, _G.cola, _G.estado, _G.parar = {}, {}, "libre", false
_G.partida = function(nombre, semilla, extra, preparar)
	-- extra.mapa = "TheRing" (modulo de MapData) juega en otro mapa; sin eso, World
	local map = WorldMap.shared()
	if extra and extra.mapa then
		_G.mapas = _G.mapas or {}
		if not _G.mapas[extra.mapa] then
			for _, x in game:GetDescendants() do
				if x.Name == extra.mapa and x:IsA("ModuleScript") and x.Parent.Name == "MapData" then _G.mapas[extra.mapa] = WorldMap.from_terrain(require(x)) end
			end
		end
		map = _G.mapas[extra.mapa]
	end
	local cfg = { seed = semilla, difficulty = 0, max_humans = 50, time_limit_s = 2400, spawn_ticks = 200 }
	for k, v in extra or {} do cfg[k] = v end
	local sim = Sim.new(map, cfg)
	local bots = sim:add_bot_players(50)
	if preparar then preparar(sim) end
	local filas, tempranos, ini = {}, 0, nil
	local real, cuadro = os.clock(), os.clock()
	-- novedades de cada jugador entre el segundo 30 y el minuto 10: construir, conquistar, regiones y mejoras (docs/como-medimos.md)
	local nov = {}
	for _, b in bots do nov[b] = { ult = 300, hueco = 0, n = 0 } end
	local duenio, dominio = {}, {}
	local function novedad(id, t)
		local v = nov[id]
		if v and t >= 300 and t <= 6000 then v.hueco = math.max(v.hueco, t - v.ult) v.ult = t v.n += 1 end
	end
	while sim.phase ~= Defs.PHASE_OVER and sim.tick < 26000 and not _G.parar do
		local d = sim:step()
		if ini then
			for _, e in d.ev do
				local k, t = e[1], sim.tick - ini
				if k == Ev.STRUCT_ADD then novedad(e[4], t)
				elseif k == Ev.CONQUEST or k == Ev.UPGRADE then novedad(e[2], t)
				elseif k == Ev.REGION then novedad(e[3], t) novedad(duenio[e[2]] or 0, t) duenio[e[2]] = e[3] end
			end
			if (sim.tick - ini) % 3000 == 0 and sim.regions then
				local h, vistos, q = 0, {}, 0
				for _, x in sim.regions.holder do if x > 0 then h += 1 if not vistos[x] then vistos[x] = true q += 1 end end end
				table.insert(dominio, h .. "/" .. q)
			end
		end
		if sim.phase ~= Defs.PHASE_SPAWN then
			ini = ini or sim.tick
			if sim.tick % 100 == 0 then
				local den, f = math.max(1, map.contestable_count - sim.fallout_count), {}
				for id = 1, sim.owner_total do
					if sim.o_alive[id] == 1 and sim.o_kind[id] ~= Defs.KIND_TRIBE then f[id] = sim.o_tiles[id] / den end
				end
				table.insert(filas, f)
			end
			if sim.tick - ini == 3000 then
				for _, b in bots do if sim.o_alive[b] == 0 then tempranos += 1 end end
			end
		end
		_G.minuto = sim.tick / 600
		if os.clock() - cuadro > 0.2 then task.wait() cuadro = os.clock() end
	end
	if _G.parar then return end
	local W = sim.winner
	if W <= 0 then
		local m = -1
		for id, p in filas[#filas] do if p > m then m, W = p, id end end
	end
	-- ventaja del ganador sobre el mejor rival al k % de la partida, de -1 a 1
	local function D(k)
		local f = filas[math.clamp(math.ceil(k / 100 * #filas), 1, #filas)]
		local a, b = f[W] or 0, 0
		for id, p in f do if id ~= W then b = math.max(b, p) end end
		return if a + b > 0 then (a - b) / (a + b) else 0
	end
	local duda = 0
	for k = 51, 100 do duda += math.min(1, k / 100 - D(k)) end
	-- cambios de lider: sostenidos 60 s y por 1 punto del mapa
	local lider, cand, desde, cambios = nil, nil, 0, 0
	for n, f in filas do
		if n > 12 then
			local m, mi = -1, nil
			for id, p in f do if p > m then m, mi = p, id end end
			if lider == nil then lider = mi
			elseif mi ~= lider and m - (f[lider] or 0) >= 0.01 then
				if cand ~= mi then cand, desde = mi, n
				elseif n - desde >= 6 then lider, cand = mi, nil cambios += 1 end
			else cand = nil end
		end
	end
	-- (la parte del que va primero cada 10 s, para probar reglas de cierre sin volver a jugar)
	local punta = {}
	for i, f in filas do
		local m, mm = 0, 0
		for _, x in f do if x > m then mm = m m = x elseif x > mm then mm = x end end
		punta[i] = { m, mm }
	end
	-- ciudades y puertos especiales al terminar (Data/Specials)
	local esp = {}
	for _, s in sim.struct_list do
		local k = if sim.special and not s.dead then sim:special(s) else nil
		if k then esp[k] = (esp[k] or 0) + 1 end
	end
	local te = {}
	for k, n in esp do table.insert(te, k .. " " .. n) end
	local hueco, cant, quedan = 0, 0, 0
	for b, v in nov do
		if sim.o_alive[b] == 1 or v.ult > 5000 then
			hueco += math.max(v.hueco, 6000 - v.ult) / 10 cant += v.n quedan += 1
		end
	end
	quedan = math.max(quedan, 1)
	_G.res[nombre] = _G.res[nombre] or {}
	table.insert(_G.res[nombre], { semilla = semilla, duda = duda / 50, min = (sim.tick - ini) / 600, razon = sim.over_reason,
		cambios = cambios, tempranos = tempranos * 2, ganador = sim.o_name[W], parte = 100 * (filas[#filas][W] or 0), seg = os.clock() - real, esp = table.concat(te, ", "), filas = filas, punta = punta,
		hueco = hueco / quedan, nov = cant / quedan, dominio = table.concat(dominio, " ") })
end
_G.encolar = function(nombre, semillas, extra, preparar)
	for _, s in semillas do table.insert(_G.cola, { nombre, s, extra, preparar }) end
	if _G.estado == "libre" then
		_G.estado = "corriendo"
		task.spawn(function()
			while #_G.cola > 0 and not _G.parar do
				local c = table.remove(_G.cola, 1)
				_G.actual = c[1] .. " " .. c[2]
				local ok, e = pcall(_G.partida, c[1], c[2], c[3], c[4])
				if not ok then _G.fallo = tostring(e) end
			end
			_G.estado = "libre"
		end)
	end
end
_G.ver = function()
	local o = { string.format("%s, en cola %d, ahora %s minuto %.1f, fallo %s", _G.estado, #_G.cola, tostring(_G.actual), _G.minuto or 0, tostring(_G.fallo)) }
	for k, l in _G.res do
		for _, r in l do
			table.insert(o, string.format("%s s%d duda %.3f | %.1f min, fin %d (0 dominio, 1 tiempo, 4 corona) | cambios %d | tempranos %.0f%% | %s %.0f%% | %.0fs | %s | hueco %.0f s, novedades %.1f | regiones/duenios c/5 min %s",
				k, r.semilla, r.duda, r.min, r.razon, r.cambios, r.tempranos, r.ganador, r.parte, r.seg, r.esp or "", r.hueco, r.nov, r.dominio))
		end
	end
	return table.concat(o, "\n")
end
return "listo"
