-- Packs the engine and a folder of effects into a demo place and a model.
-- Called by vfx.py: build.luau <engine folder> <effects folder> <out folder>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local ENGINE, EFFECTS, OUT = process.args[1], process.args[2], process.args[3]

local function script(class, name, file)
	local s = roblox.Instance.new(class)
	s.Name = name
	s.Source = fs.readFile(file)
	return s
end

local function engine()
	local root = script("ModuleScript", "VFXEngine", ENGINE .. "/VFXEngine/init.luau")
	for _, n in { "Canvas", "Util" } do
		script("ModuleScript", n, `{ENGINE}/VFXEngine/{n}.luau`).Parent = root
	end
	local effects = roblox.Instance.new("Folder")
	effects.Name = "Effects"
	effects.Parent = root
	for _, f in fs.readDir(EFFECTS) do
		if f:sub(-5) == ".luau" then
			script("ModuleScript", f:sub(1, -6), `{EFFECTS}/{f}`).Parent = effects
		end
	end
	return root
end

fs.writeFile(OUT .. "/VFXEngine.rbxm", roblox.serializeModel({ engine() }))

local game = roblox.Instance.new("DataModel")
engine().Parent = game:GetService("ReplicatedStorage")
local demo = script("LocalScript", "Demo", ENGINE .. "/Demo/init.client.luau")
script("ModuleScript", "Stages", ENGINE .. "/Demo/Stages.luau").Parent = demo
local scripts = roblox.Instance.new("StarterPlayerScripts")
scripts.Parent = game:GetService("StarterPlayer")
demo.Parent = scripts
game:GetService("Players").CharacterAutoLoads = false
game:GetService("Workspace")
game:GetService("Lighting")
fs.writeFile(OUT .. "/VFXEngine.rbxl", roblox.serializePlace(game))

local check = roblox.deserializePlace(fs.readFile(OUT .. "/VFXEngine.rbxl"))
for _, d in check:GetDescendants() do
	if d:IsA("LuaSourceContainer") then
		print(d:GetFullName())
	end
end
