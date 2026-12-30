--!nocheck
-- Desde la raiz del repo: lune run armador/verificar.luau Conquistia.rbxlx
local fs = require("@lune/fs")
local process = require("@lune/process")
local game = require("@lune/roblox").deserializePlace(fs.readFile(assert(process.args[1], "Falta el .rbxlx")))
local expected = {}
local function normalized(s)
	return (s:gsub("\r\n", "\n"))
end
local function verify(folder, target)
	for _, file in fs.readDir(folder) do
		local path = folder .. "/" .. file
		if fs.isDir(path) then
			if file ~= "Dev" then
				verify(path, assert(target:FindFirstChild(file), path))
			end
		elseif file:match("%.luau$") then
			local name = file:gsub("%.luau$", ""):gsub("%.client$", ""):gsub("%.server$", "")
			local node = if name == "init" then target else assert(target:FindFirstChild(name), path)
			local class = if file:match("%.client%.luau$") then "LocalScript"
				elseif file:match("%.server%.luau$") then "Script" else "ModuleScript"
			assert(node.ClassName == class and not expected[node], path)
			assert(normalized(node.Source) == normalized(fs.readFile(path)), "Diferencia en " .. path)
			expected[node] = true
		end
	end
end
verify("src/server", game:GetService("ServerScriptService").AirfrontServer)
verify("src/client", game:GetService("StarterPlayer").StarterPlayerScripts.AirfrontClient)
verify("src/shared", game:GetService("ReplicatedStorage").Airfront)
local n = 0
for _, node in game:GetDescendants() do
	assert(node.Name ~= "Dev" and node.Name ~= "Pruebas", node:GetFullName())
	if node:IsA("LuaSourceContainer") then
		assert(expected[node], "Script extra en " .. node:GetFullName())
		n += 1
	end
end
assert(n > 0 and not game:GetService("Players").CharacterAutoLoads)
print("Lugar verificado. " .. n .. " scripts coinciden con src. Sin Dev ni Pruebas.")
