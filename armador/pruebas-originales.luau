-- Corre las pruebas de base-roworld/tests dentro de Studio (Edit), sin el programa "lune" que piden.
-- El lugar se arma con:  node armador/armar-pruebas.js salida.rbxlx
-- Uso:  local P = require(game.ServerStorage.PruebasOriginales)   P.correr("nuestro", {"stars","shop"})   return P.ver()
local P = { res = {}, orden = {}, estado = "libre", actual = "" }
local Http = game:GetService("HttpService")
local raiz = script.Parent:WaitForChild("Arboles")
local function busca(arbol, ruta)
	local n = raiz:FindFirstChild(arbol)
	for _, p in string.split(ruta, "/") do
		n = n and n:FindFirstChild(p)
	end
	return n
end
local function normal(base, rel)
	local partes = string.split(base, "/")
	table.remove(partes)
	for _, p in string.split(rel, "/") do
		if p == ".." then table.remove(partes) elseif p ~= "." then table.insert(partes, p) end
	end
	return table.concat(partes, "/")
end
local SALIR = {}
local ARBOL = ""
local Enc = game:GetService("EncodingService")
local function a_bytes(v) return if type(v) == "string" then buffer.fromstring(v) else v end
local function de_bytes(v, b) return if type(v) == "string" then buffer.tostring(b) else b end
local function lune(nombre)
	if nombre == "roblox" then
		return { Vector2 = Vector2, Vector3 = Vector3, Color3 = Color3, CFrame = CFrame, Vector2int16 = Vector2int16, Vector3int16 = Vector3int16, Rect = Rect, UDim = UDim, UDim2 = UDim2, NumberRange = NumberRange, NumberSequence = NumberSequence, NumberSequenceKeypoint = NumberSequenceKeypoint }
	elseif nombre == "process" then
		return { args = {}, env = {}, exit = function(c) error(SALIR, 0) end }
	elseif nombre == "task" then
		return task
	elseif nombre == "serde" then
		return { encode = function(_, v) return Http:JSONEncode(v) end, decode = function(_, v) return Http:JSONDecode(v) end,
			compress = function(_, v) return de_bytes(v, Enc:CompressBuffer(a_bytes(v), Enum.CompressionAlgorithm.Zstd)) end,
			decompress = function(_, v) return de_bytes(v, Enc:DecompressBuffer(a_bytes(v), Enum.CompressionAlgorithm.Zstd)) end }
	elseif nombre == "fs" then
		-- (archivos: solo los .luau del arbol)
		return { readFile = function(r) local m = busca(ARBOL, (string.gsub(r, "%.luau$", ""))) return if m then m.Source else error("no hay archivo " .. r, 0) end,
			isFile = function(r) return busca(ARBOL, (string.gsub(r, "%.luau$", ""))) ~= nil end, isDir = function(r) return busca(ARBOL, r) ~= nil end,
			writeFile = function() end, writeDir = function() end,
			readDir = function(r) local l = {} for _, m in busca(ARBOL, r):GetChildren() do table.insert(l, m.Name .. (if m:IsA("ModuleScript") then ".luau" else "")) end return l end }
	end
	error("NO SE PUEDE ACA: @lune/" .. nombre, 0)
end
local function una(arbol, nombre)
	ARBOL = arbol
	local salida, cache = {}, {}
	local function imprime(...)
		local t = table.pack(...)
		for i = 1, t.n do t[i] = tostring(t[i]) end
		table.insert(salida, table.concat(t, " "))
	end
	local entorno = {}
	local function carga(ruta)
		if cache[ruta] then return cache[ruta][1] end
		local m = busca(arbol, ruta) or busca(arbol, ruta .. "/init")
		if m == nil then error("no existe " .. ruta, 0) end
		local fn, e = loadstring("local require, game, script, workspace, print, warn, getfenv = ...; " .. m.Source, ruta)
		if fn == nil then error("sintaxis " .. tostring(e), 0) end
		local r = fn(function(q)
			if type(q) == "string" and string.sub(q, 1, 6) == "@lune/" then return lune(string.sub(q, 7)) end
			return carga(normal(ruta, q))
		end, nil, nil, nil, imprime, imprime, function() return entorno end)
		cache[ruta] = { r }
		return r
	end
	local t0 = os.clock()
	local ok, e = xpcall(carga, function(x) return if x == SALIR then x else tostring(x) .. "\n" .. debug.traceback() end, "tests/" .. nombre)
	local fallas, bien = {}, 0
	for _, l in salida do
		if string.find(l, "^FAIL") or string.find(l, "^%s+FAIL") then table.insert(fallas, l) elseif string.find(l, "^%s*ok") then bien += 1 end
	end
	return { ok = ok or e == SALIR, e = if ok or e == SALIR then nil else string.sub(tostring(e), 1, 420), bien = bien, fallas = fallas, seg = os.clock() - t0, ultima = salida[#salida] }
end
function P.lista()
	local l = {}
	for _, m in raiz:GetChildren()[1].tests:GetChildren() do
		if m:IsA("ModuleScript") then table.insert(l, m.Name) end
	end
	table.sort(l)
	return l
end
function P.correr(arbol, nombres)
	task.spawn(function()
		P.estado = "corriendo"
		for _, n in nombres do
			P.actual = arbol .. "/" .. n
			task.wait()
			local hecho, r = false, nil
			local co = task.defer(function() r = una(arbol, n) hecho = true end) -- (defer: si Studio la corta por tiempo, la cola sigue)
			local t0 = os.clock()
			while not hecho and os.clock() - t0 < 90 do task.wait(0.05) end
			if not hecho then pcall(task.cancel, co) r = { ok = false, e = "mas de 90 s", bien = 0, fallas = {}, seg = 90 } end
			P.res[arbol .. "/" .. n] = r
			table.insert(P.orden, arbol .. "/" .. n)
		end
		P.estado = "libre"
	end)
end
-- Lo que falla en `a` y no falla igual en `b` (por el texto de cada falla).
function P.comparar(a, b)
	local o, iguales, bien = {}, 0, 0
	for k, r in P.res do
		local n = string.match(k, "^" .. a .. "/(.+)$")
		if n == nil then continue end
		local s = P.res[b .. "/" .. n]
		if r.ok and #r.fallas == 0 then bien += 1 continue end
		local antes = {}
		for _, f in if s then s.fallas else {} do antes[f] = true end
		local nuevas = {}
		for _, f in r.fallas do if not antes[f] then table.insert(nuevas, string.sub(f, 1, 150)) end end
		local ea, eb = string.match(r.e or "", "^[^\n]*"), string.match(if s then s.e or "" else "", "^[^\n]*")
		if #nuevas == 0 and (ea == eb or #r.fallas > 0 and s and #s.fallas > 0) then iguales += 1 else
			table.insert(o, string.format("%s: %d bien (antes %s) | %s | %s", n, r.bien, if s then s.bien .. (if s.ok and #s.fallas == 0 then " TODO BIEN" else " con fallas") else "no existia", string.sub(ea or "", 1, 160), table.concat(nuevas, " | ")))
		end
	end
	table.sort(o)
	return string.format("%s: %d bien, %d fallan igual que en %s, %d distintas\n", a, bien, iguales, b, #o) .. table.concat(o, "\n")
end
function P.ver(todo)
	local o, b, m = {}, 0, 0
	for _, k in P.orden do
		local r = P.res[k]
		if r.ok and #r.fallas == 0 then b += 1 else m += 1 end
		if todo or not (r.ok and #r.fallas == 0) then
			table.insert(o, string.format("%s %s (%d bien, %.1f s) %s %s", if r.ok and #r.fallas == 0 then "BIEN" else "MAL ", k, r.bien, r.seg, r.e or "", table.concat(r.fallas, " | ")))
		end
	end
	return string.format("%s %s: %d bien, %d mal\n", P.estado, P.actual, b, m) .. table.concat(o, "\n")
end
return P
