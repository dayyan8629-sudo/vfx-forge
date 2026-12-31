-- Runs the real engine outside Roblox (needs Lune) and writes what it draws to JSON for render.js.
-- Every property write is also made on a real Roblox instance, so wrong names or types fail here.
-- Called by vfx.py: simulate.luau <engine folder> <effects folder> <out folder> <fps> <name,name|*> <options json> <view>
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local net = require("@lune/serde")
local process = require("@lune/process")
local roblox = require("@lune/roblox")

-- Lune's CFrame.lookAt faces the wrong way (180 degrees off Roblox), so build it from its axes
local function lookAt(from, to)
	local z = (from - to).Unit
	local x = roblox.Vector3.new(0, 1, 0):Cross(z)
	x = if x.Magnitude > 1e-4 then x.Unit else roblox.Vector3.new(1, 0, 0)
	return roblox.CFrame.fromMatrix(from, x, z:Cross(x), z)
end
local CFrameFixed = setmetatable({ lookAt = lookAt }, { __index = roblox.CFrame })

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
local camera = newInstance("Camera")
camera.CFrame, camera.FieldOfView = roblox.CFrame.new(), 40
rawset(workspace, "CurrentCamera", camera)
rawset(workspace, "BulkMoveTo", function(_, parts, cfs)
	assert(#parts == #cfs)
	for i, p in parts do
		p.CFrame = cfs[i]
	end
end)

local render
local RunService = {
	IsClient = function() return true end,
	BindToRenderStep = function(_, _, _, fn) render = fn end,
	UnbindFromRenderStep = function() render = nil end,
}
local env = {
	game = { GetService = function(_, n) return ({ RunService = RunService, GuiService = { ReducedMotionEnabled = false } })[n] end },
	workspace = workspace,
	Instance = { new = newInstance },
	Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 1 } }, { __index = function(_, k) return roblox.Enum[k] end }),
	task = { spawn = function(f, ...) f(...) end, wait = function() end },
	typeof = function(x) return if type(x) == "table" and rawget(x, "ClassName") then "Instance" else typeof(x) end,
	math = setmetatable({ noise = function(x, y) return math.sin(x * 2.1 + y) * math.cos(x * 1.3 + y * 5) * 0.5 end }, { __index = math }),
	warn = function(m) error(m, 0) end,
}
for _, k in { "CFrame", "Vector3", "Color3", "ColorSequence", "NumberSequence" } do
	env[k] = roblox[k]
end

env.CFrame = CFrameFixed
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
	if options.Bright then -- the same effect in a daylight map
		stage.ambient, stage.sun, stage.bright = roblox.Color3.fromHex("B4B6CC"), 1.6, true
	end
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
	for i, p in folder:GetChildren() do
		if stage.bright and i <= 5 then p.Color = roblox.Color3.fromHex(if i == 1 then "86B36B" else "A9D3F2") end
		dumpPart(p, static)
	end
	local view = lookAt(eye, stage.look)
	camera.CFrame, camera.FieldOfView = view, 40
	local seenFolders = { 1 } -- one finished canvas is kept for reuse
	local before = created
	local handle = VFX.Play(name, roblox.CFrame.new(stage.at or roblox.Vector3.zero), table.clone(options))
	local effect = VFX.Effects[name]
	local frames, most, counts, sizes = {}, 0, {}, {}
	local reachX, reachY = 0, 0
	while render do
		camera.CFrame, camera.FieldOfView = view, 40 -- what a game's camera script does every frame
		if effect.Loop and handle.time >= effect.Duration - (effect.FadeOut or 0.4) then
			handle:Finish()
		end
		render(1 / fps)
		if not render then break end
		local fxs = camera._children[1]
		local p, l = camera.CFrame.Position, camera.CFrame.LookVector
		local shot = { r(p.X), r(p.Y), r(p.Z), r(l.X), r(l.Y), r(l.Z), r(camera.FieldOfView) }
		if fxs and fxs.Enabled then
			local tint = fxs.TintColor
			for _, x in { fxs.Brightness, tint.R, tint.G, tint.B } do table.insert(shot, r(x)) end
		end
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
		local seen = 0 -- rough visible size, to tell a clean ending from a cut
		for _, p in parts do seen += p[3][2] * p[3][3] * (1 - p[5]) end
		for _, b in beams do
			local dx, dy, dz = b[1][1] - b[4][1], b[1][2] - b[4][2], b[1][3] - b[4][3]
			seen += math.sqrt(dx * dx + dy * dy + dz * dz) * (b[7] + b[8]) / 2 * (1 - b[11])
		end
		table.insert(sizes, r(seen))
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
		table.insert(frames, { parts, beams, lights, shot })
	end
	fs.writeFile(`{out}/{name}.json`, net.encode("json", {
		eye = { r(eye.X), r(eye.Y), r(eye.Z) }, look = { stage.look.X, stage.look.Y, stage.look.Z },
		ambient = rgb(stage.ambient), sun = stage.sun, stage = static, frames = frames,
	}))
	report[name] = {
		seconds = VFX.Effects[name].Duration, frames = #frames, mostPieces = most, instances = created - before,
		firstPieces = counts[1], lastPieces = counts[#counts], leftBehind = #workspace._children - #seenFolders,
		reachSideways = r(reachX), reachUp = r(reachY), pieces = counts, sizes = sizes, loop = effect.Loop == true,
	}
end
fs.writeFile(out .. "/report.json", net.encode("json", report))
