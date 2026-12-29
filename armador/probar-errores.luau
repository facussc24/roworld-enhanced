-- Reproduce los errores del codigo original que arreglamos. Pegar entero en execute_luau (Edit, timeout 110).
-- En el original (git HEAD de base-roworld) cada renglon tiene que decir ERROR; en el nuestro, BIEN.
local Core = game.ReplicatedStorage.Airfront.Core
local Defs, WorldMap, Sim, Unit = require(Core.Defs), require(Core.WorldMap), require(Core.Sim), nil
local map = WorldMap.shared()
local o = {}
local function anota(nombre, bien, detalle) table.insert(o, (if bien then "BIEN   " else "ERROR  ") .. nombre .. ": " .. tostring(detalle)) end
local function prueba(nombre, fn)
	local ok, e = pcall(fn)
	if not ok then table.insert(o, "NO CORRIO  " .. nombre .. ": " .. tostring(e)) end
	task.wait()
end
local function sim_con(n, extra)
	local cfg = { seed = 7, difficulty = 0, max_humans = 4, tribes = 0, nations = false, time_limit_s = 0, spawn_ticks = 30 }
	for k, v in extra or {} do cfg[k] = v end
	local s = Sim.new(map, cfg)
	local ids = {}
	for i = 1, n do ids[i] = s:add_human("k" .. i, "P" .. i) end
	return s, ids
end
local function tierra(desde) -- una casilla de llanura rodeada de tierra
	for t = desde, map.N - 1 do
		if map:is_contestable(t) and not map:is_coastal(t) and map:is_contestable(t + 20) and map:is_contestable(t - 20) and map:is_contestable(t + 20 * map.W) then return t end
	end
end

prueba("recarga rapida del antimisiles", function()
	local s, ids = sim_con(1)
	for _ = 1, 40 do s:step() end
	s.o_unlock[ids[1]] = Defs.UNLOCK.reload2x
	local st = s:add_struct(Defs.S_SAM, ids[1], tierra(map.W * 400))
	st.active = true
	s:upgrade_struct(st)
	local marca = st.shots[#st.shots]
	anota("recarga rapida del antimisiles", marca < s.tick, "marca " .. marca .. ", ahora " .. s.tick)
end)

prueba("lugar elegido en el ultimo instante", function()
	local s, ids = sim_con(1)
	while s.spawn_left > 1 do s:step() end
	local t = tierra(map.W * 450)
	s:submit(ids[1], { type = "spawn", tile = t }) -- entra adentro del ultimo paso
	for _ = 1, 3 do s:step() end
	local dueno = buffer.readi32(s.owner, t * 4)
	anota("lugar elegido en el ultimo instante", dueno == ids[1], "la casilla elegida es de " .. dueno .. ", yo soy " .. ids[1])
end)

prueba("bomba Mega sobre un companiero", function()
	local s, ids = sim_con(4, { teams = 2 })
	s:assign_teams()
	for _ = 1, 40 do s:step() end
	local yo, socio = ids[1], nil
	for i = 2, 4 do if s:same_team(yo, ids[i]) then socio = ids[i] end end
	local t = tierra(map.W * 420 + 1100)
	s:add_struct(Defs.S_CITY, socio, t + 12)
	local dicho = ""
	local msg = s.msg
	s.msg = function(self, a, b, texto) if a == yo then dicho = texto end return msg(self, a, b, texto) end
	s.o_unlock[yo] = 255
	s.o_gold[yo] = 1e9
	s:launch_nuke(yo, "mega", t)
	anota("bomba Mega sobre un companiero", dicho:find("teammate") ~= nil, "el juego dijo: " .. dicho)
end)

prueba("barco de guerra y mercante en otro mar", function()
	local s, ids = sim_con(2)
	for _ = 1, 40 do s:step() end
	-- dos casillas de agua cercanas de mares distintos
	local W, a, b = map.W, nil, nil
	local body = s.nav.body
	for t = 40 * W, map.N - 40 * W, 3 do
		local x = buffer.readu16(body, t * 2)
		if x ~= 0 and buffer.readi32(s.nav.region, t * 4) >= 0 then
			for _, d in { 24, 24 * W } do
				local y = buffer.readu16(body, (t + d) * 2)
				if y ~= 0 and y ~= x and buffer.readi32(s.nav.region, (t + d) * 4) >= 0 then a, b = t, t + d break end
			end
		end
		if a then break end
	end
	assert(a, "no hay dos mares cercanos")
	local puerto = { owner = ids[1], water = a, tile = a, kind = Defs.S_PORT, level = 1, active = true, dead = false, sid = 999999 }
	table.insert(s.port_list, puerto)
	local u = { kind = Defs.U_WARSHIP, owner = ids[1], patrol = a, shelled = {}, uid = 1, state = 0 }
	local v = { kind = Defs.U_TRADE, owner = ids[2], uid = 2, dead = false, dst_sid = 0 }
	s.unit_list = { v }
	s._ship_pos = { b }
	s._ships_near = function() return { 1 }, 1 end
	s._safe_from_pirates = function() return false end
	local blanco = s:_find_target(u, a, true)
	anota("barco de guerra y mercante en otro mar", blanco == nil, if blanco then "lo persigue aunque no puede llegar" else "lo ignora")
end)

prueba("estrellas", function()
	local MS
	for _, x in game:GetDescendants() do if x.Name == "MatchServer" and x:IsA("ModuleScript") then MS = require(x) end end
	local ahora, pagos = 0, {}
	local function servidor()
		pagos = {}
		return MS.new({
			make_sim = function(cfg) cfg.tribes = 0 cfg.nations = false cfg.spawn_ticks = 20 return Sim.new(map, cfg) end,
			send = function() end, peers = function() return { "ana", "beto" } end, now_ms = function() return ahora end, log = function() end,
			on_result = function(peer, r) table.insert(pagos, { peer, r.shares, r.minutes }) end,
		})
	end
	local function correr(s, seg) for _ = 1, seg * 10 do ahora += 100 s:process(0.1) if _ % 40 == 0 then task.wait() end end end
	local function empezar()
		local s = servidor()
		s:join("ana", { uid = "1", name = "Ana" })
		s:join("beto", { uid = "2", name = "Beto" })
		local t = 0
		while not (s:sim() and s:sim().phase == Defs.PHASE_PLAYING) and t < 90 do correr(s, 1) t += 1 end
		assert(s:sim(), "no arranco")
		correr(s, 70)
		return s
	end
	local s = empezar()
	s:leave("ana")
	local p1 = pagos[1] and pagos[1][3]
	correr(s, 3)
	s:join("ana", { uid = "1", name = "Ana" })
	correr(s, 3)
	s:leave("ana")
	local p2 = pagos[2] and pagos[2][3] or 0
	anota("salir y volver a entrar cobra dos veces", p2 < (p1 or 0) / 2, string.format("minutos pagados: la primera vez %s, la segunda %s", tostring(p1), tostring(p2)))
	s = empezar()
	s:shutdown("cierre")
	anota("cierre del servidor sin pagar", #pagos == 2, #pagos .. " de 2 personas cobraron")
	s = empezar()
	s:_abort_match("falla")
	anota("partida que falla sin pagar", #pagos == 2, #pagos .. " de 2 personas cobraron")
end)
return table.concat(o, "\n")
