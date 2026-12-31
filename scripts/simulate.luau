-- Runs the real engine outside Roblox (needs Lune) and writes what it draws to JSON for render.js.
-- Every property write is also made on a real Roblox instance, so wrong names or types fail here.
-- Called by vfx.py: simulate.luau <engine folder> <effects folder> <out folder> <fps> <name,name|*> <options json> <view>
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local net = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

local SRC, EFFECTS, out = process.args[1], process.args[2], process.args[3]
local fps, only = tonumber(process.args[4]), process.args[5]
local options = net.decode("json", process.args[6] or "{}")
local view = process.args[7] or "play"

local created = 0
local shadows = {}
local function newInstance(class)
	created += 1
	shadows[class] = shadows[class] or roblox.Instance.new(class)
	local shadow = shadows[class]
	local props, children = { ClassName = class, Enabled = true, Transparency = 0 }, {}
	local self
	self = setmetatable({}, {
		__index = function(_, k)
			if k == "Destroy" then
				return function() self.Parent = nil end
			elseif k == "GetChildren" then
				return function() return table.clone(children) end
			elseif k == "_children" then
				return children
			end
			return props[k]
		end,
		__newindex = function(_, k, v)
			if k == "Parent" then
				if props.Parent then
					local list = props.Parent._children
					table.remove(list, table.find(list, self))
				end
				if v then
					table.insert(v._children, self)
				end
			elseif k == "Position" and class == "Attachment" then
				shadow.CFrame = roblox.CFrame.new(v)
			elseif k ~= "Attachment0" and k ~= "Attachment1" then
				shadow[k] = v
			end
			props[k] = v
		end,
	})
	return self
end

local workspace = newInstance("Folder")
rawset(workspace, "CurrentCamera", { CFrame = roblox.CFrame.new() })
rawset(workspace, "BulkMoveTo", function(_, parts, cfs)
	assert(#parts == #cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end)

local render
local RunService = {
	IsClient = function() return true end,
	RenderStepped = {
		Connect = function(_, fn)
			render = fn
			return { Disconnect = function() render = nil end }
		end,
	},
}
local env = {
	game = { GetService = function(_, n) return ({ RunService = RunService })[n] end },
	workspace = workspace,
	Instance = { new = newInstance },
	Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 1 } }, { __index = function(_, k) return roblox.Enum[k] end }),
	task = { spawn = function(f) f() end },
	warn = function(m) error(m, 0) end,
}
for _, k in { "CFrame", "Vector3", "Color3", "ColorSequence", "NumberSequence" } do
	env[k] = roblox[k]
end

-- Lune's NumberSequence.new(a, b) and ColorSequence.new(a, b) may drop b; Roblox does not
for name, key in { NumberSequence = "NumberSequenceKeypoint", ColorSequence = "ColorSequenceKeypoint" } do
	env[name] = { new = function(a, b)
		return roblox[name].new({ roblox[key].new(0, a), roblox[key].new(1, if b == nil then a else b) })
	end }
end

local load
local function node(path, parent, name)
	local self = { Name = name, Parent = parent, path = path }
	if fs.isDir(path) then
		for _, f in fs.readDir(path) do
			local child = f:gsub("%.luau$", "")
			if child ~= "init" and child ~= "init.client" then
				self[child] = node(path .. "/" .. f, self, child)
			end
		end
		function self.GetChildren()
			local list = {}
			for k, v in self do
				if k ~= "Parent" and type(v) == "table" then
					table.insert(list, v)
				end
			end
			return list
		end
	end
	return self
end
local cache = {}
function load(n)
	if cache[n] == nil then
		local file = if fs.isDir(n.path) then n.path .. "/init.luau" else n.path
		local e = table.clone(env)
		e.script, e.require = n, load
		cache[n] = luau.load(fs.readFile(file), { debugName = file, environment = e })()
	end
	return cache[n]
end

local engine = node(SRC .. "/VFXEngine", nil, "VFXEngine")
engine.Effects = node(EFFECTS, engine, "Effects")
local VFX = load(engine)
local Stages = load(node(SRC .. "/Demo/Stages.luau", nil, "Stages"))

local function r(x) 
	assert(x == x and math.abs(x) < 1e7, "bad number")
	return math.floor(x * 1000 + 0.5) / 1000
end
local function rgb(c) return { r(c.R), r(c.G), r(c.B) } end
local function cfr(cf)
	local t = { cf:GetComponents() }
	for i, x in t do t[i] = r(x) end
	return t
end
local function dumpPart(p, list)
	if p.CFrame.Position.Y > 1e5 then return end
	local shape = if p.ClassName == "WedgePart" then "Wedge"
		elseif p._children[1] then "Egg"
		elseif p.Shape then p.Shape.Name else "Block"
	table.insert(list, { shape, cfr(p.CFrame), { r(p.Size.X), r(p.Size.Y), r(p.Size.Z) }, rgb(p.Color), r(p.Transparency),
		if p.Material.Name == "Neon" then 1 else 0 })
end

fs.writeDir(out)
local names = {}
for name in VFX.Effects do
	if only == "*" or table.find(only:split(","), name) then
		table.insert(names, name)
	end
end
table.sort(names)
assert(#names > 0, "no effect called " .. only)
local report = {}
for _, name in names do
	local stage = Stages.Get(name, VFX.Effects[name])
	local back = stage.eye - stage.look
	if view == "top" then
		back = roblox.Vector3.new(0, back.Magnitude, 0.01)
	elseif view ~= "play" then
		back = roblox.CFrame.Angles(0, if view == "side" then math.pi / 2 else math.pi, 0):VectorToWorldSpace(back)
	end
	local eye = stage.look + back
	local folder = newInstance("Folder")
	stage.build(folder)
	local static = {}
	for _, p in folder:GetChildren() do dumpPart(p, static) end
	workspace.CurrentCamera.CFrame = roblox.CFrame.lookAt(eye, stage.look)
	local before = created
	local handle = VFX.Play(name, roblox.CFrame.new(stage.at or roblox.Vector3.zero), table.clone(options))
	local frames, most, counts = {}, 0, {}
	local reachX, reachY = 0, 0
	while render do
		render(1 / fps)
		if not render then break end
		local parts, beams, lights = {}, {}, {}
		local fx = handle.canvas.folder
		for _, p in fx._children do
			if p.Name ~= "Host" then dumpPart(p, parts) end
		end
		local host = handle.canvas.host
		for _, b in host._children do
			if b.ClassName == "Beam" and b.Enabled then
				assert(b.Width0 <= 10 and b.Width1 <= 10, "beam too wide")
				local a0, a1 = host.CFrame * b.Attachment0.CFrame, host.CFrame * b.Attachment1.CFrame
				local ck, tk = b.Color.Keypoints, b.Transparency.Keypoints
				local x0, x1 = a0.RightVector, a1.RightVector
				table.insert(beams, { { r(a0.X), r(a0.Y), r(a0.Z) }, { r(x0.X), r(x0.Y), r(x0.Z) }, r(b.CurveSize0),
					{ r(a1.X), r(a1.Y), r(a1.Z) }, { r(x1.X), r(x1.Y), r(x1.Z) }, r(b.CurveSize1), r(b.Width0), r(b.Width1),
					rgb(ck[1].Value), rgb(ck[#ck].Value), r(tk[1].Value), r(tk[#tk].Value), b.LightEmission, r(b.ZOffset), b.Segments })
			elseif b._children[1] and b._children[1].Enabled then
				local l = b._children[1]
				local p = host.CFrame * b.Position
				table.insert(lights, { { r(p.X), r(p.Y), r(p.Z) }, rgb(l.Color), l.Range, r(l.Brightness) })
			end
		end
		most = math.max(most, #parts + #beams)
		table.insert(counts, #parts + #beams)
		local origin = handle.canvas.origin.Position
		for _, p in parts do
			reachX = math.max(reachX, math.abs(p[2][1] - origin.X), math.abs(p[2][3] - origin.Z))
			reachY = math.max(reachY, p[2][2] - origin.Y)
		end
		for _, b in beams do
			for _, q in { b[1], b[4] } do
				reachX = math.max(reachX, math.abs(q[1] - origin.X), math.abs(q[3] - origin.Z))
				reachY = math.max(reachY, q[2] - origin.Y)
			end
		end
		table.insert(frames, { parts, beams, lights })
	end
	fs.writeFile(`{out}/{name}.json`, net.encode("json", {
		eye = { r(eye.X), r(eye.Y), r(eye.Z) }, look = { stage.look.X, stage.look.Y, stage.look.Z },
		ambient = rgb(stage.ambient), sun = stage.sun, stage = static, frames = frames,
	}))
	report[name] = {
		seconds = VFX.Effects[name].Duration, frames = #frames, mostPieces = most, instances = created - before,
		firstPieces = counts[1], lastPieces = counts[#counts], leftBehind = #workspace._children,
		reachSideways = r(reachX), reachUp = r(reachY), pieces = counts,
	}
end
fs.writeFile(out .. "/report.json", net.encode("json", report))
