-- Canvas: an immediate-mode 3D "drawing board" made of pooled Roblox instances.
-- Every frame an effect draws its whole picture again (ball, ribbon, ring ...). The canvas
-- reuses the same Parts and Beams, so nothing is created or destroyed while an effect plays.
-- No textures, meshes or uploaded assets are needed.
local U = require(script.Parent.Util)

local Canvas = {}
Canvas.__index = Canvas

local FAR = CFrame.new(0, 1e6, 0)
local KAPPA = 4 / 3
local v3 = Vector3.new

local function basis(p, x)
	-- CFrame at p whose X axis points along x
	local ref = if math.abs(x.Y) > 0.95 then Vector3.zAxis else Vector3.yAxis
	local z = x:Cross(ref).Unit
	return CFrame.fromMatrix(p, x, z:Cross(x), z)
end

function Canvas.new(origin: CFrame, scale: number, parent: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "VFX"
	local host = Instance.new("Part")
	host.Name = "Host"
	host.Anchored = true
	host.CanCollide = false
	host.CanTouch = false
	host.CanQuery = false
	host.CastShadow = false
	host.Transparency = 1
	host.Size = Vector3.one
	host.CFrame = origin
	host.Parent = folder
	folder.Parent = parent
	return setmetatable({
		folder = folder,
		host = host,
		origin = origin,
		scale = scale,
		cf = CFrame.new(),
		s = scale,
		cam = v3(0, 0, 50),
		pools = {},
		used = {},
		seen = {},
		moveParts = {},
		moveCFs = {},
	}, Canvas)
end

local function make(self, kind)
	if kind == "Attachment" then
		local a = Instance.new("Attachment")
		a.Parent = self.host
		return a
	elseif kind == "Beam" then
		local b = Instance.new("Beam")
		b.FaceCamera = true
		b.LightInfluence = 0
		b.Parent = self.host
		return b
	elseif kind == "Light" then
		local a = Instance.new("Attachment")
		a.Parent = self.host
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = a
		return l
	end
	local p
	if kind == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		if kind == "Ball" then
			p.Shape = Enum.PartType.Ball
		elseif kind == "Cylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif kind == "Egg" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
	end
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = self.folder
	return p
end

-- next free instance of a kind, with a table that remembers what was last written to it
local function take(self, kind)
	local pool = self.pools[kind]
	if not pool then
		pool = {}
		self.pools[kind] = pool
	end
	local n = (self.used[kind] or 0) + 1
	self.used[kind] = n
	local e = pool[n]
	if not e then
		e = { inst = make(self, kind), last = {} }
		pool[n] = e
	end
	return e
end

local function set(e, key, value)
	if e.last[key] ~= value then
		e.last[key] = value
		e.inst[key] = value
	end
end

---------------------------------------------------------------- frame

function Canvas:Begin(cameraWorldPosition: Vector3)
	table.clear(self.used)
	self.moveParts, self.moveCFs = {}, {}
	self.cf, self.s = CFrame.new(), self.scale
	self.cam = self.origin:PointToObjectSpace(cameraWorldPosition) / self.scale
	if self.host.CFrame ~= self.origin then
		self.host.CFrame = self.origin
	end
end

function Canvas:Finish()
	for kind, pool in self.pools do
		local used = self.used[kind] or 0
		for i = used + 1, self.seen[kind] or 0 do
			local e = pool[i]
			if kind == "Beam" or kind == "Light" then
				set(e, "Enabled", false)
			elseif kind ~= "Attachment" then
				table.insert(self.moveParts, e.inst)
				table.insert(self.moveCFs, FAR)
			end
		end
		self.seen[kind] = used
	end
	if #self.moveParts > 0 then
		workspace:BulkMoveTo(self.moveParts, self.moveCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Canvas:Destroy()
	self.folder:Destroy()
end

-- run fn with everything it draws moved by cf and scaled by s
function Canvas:With(cf: CFrame, s: number, fn: () -> ())
	local oldCf, oldS, oldCam = self.cf, self.s, self.cam
	self.cf = oldCf * (cf - cf.Position + cf.Position * oldS)
	self.s = oldS * s
	self.cam = cf:PointToObjectSpace(oldCam) / s
	fn()
	self.cf, self.s, self.cam = oldCf, oldS, oldCam
end

---------------------------------------------------------------- solids

-- mat: nil or true = glowing flat colour (Neon), false = lit plastic
local function solid(self, kind, cf, size, color, transp, lit)
	transp = transp or 0
	size *= self.s
	if transp >= 0.99 or math.min(size.X, size.Y, size.Z) <= 0.004 then
		return
	end
	local e = take(self, kind)
	set(e, "Size", v3(math.max(size.X, 0.05), math.max(size.Y, 0.05), math.max(size.Z, 0.05)))
	set(e, "Color", color)
	set(e, "Transparency", transp)
	set(e, "Material", if lit then Enum.Material.SmoothPlastic else Enum.Material.Neon)
	table.insert(self.moveParts, e.inst)
	table.insert(self.moveCFs, self.origin * self.cf * (cf - cf.Position + cf.Position * self.s))
end

function Canvas:Ball(p, r, color, transp, lit)
	solid(self, "Ball", CFrame.new(p), Vector3.one * r * 2, color, transp, lit)
end

function Canvas:Egg(cf, size, color, transp, lit)
	solid(self, "Egg", cf, size, color, transp, lit)
end

function Canvas:Block(cf, size, color, transp, lit)
	solid(self, "Block", cf, size, color, transp, lit)
end

function Canvas:Wedge(cf, size, color, transp, lit)
	solid(self, "Wedge", cf, size, color, transp, lit)
end

-- round rod from a to b
function Canvas:Rod(a, b, r, color, transp, lit)
	local d = b - a
	if d.Magnitude < 1e-3 then
		return
	end
	solid(self, "Cylinder", basis((a + b) / 2, d.Unit), v3(d.Magnitude, r * 2, r * 2), color, transp, lit)
end

-- flat disc lying on the ground
function Canvas:Disc(p, r, color, transp, lit)
	solid(self, "Cylinder", CFrame.new(p) * CFrame.Angles(0, 0, math.pi / 2), v3(0.06, r * 2, r * 2), color, transp, lit)
end

-- filled triangle made from two wedges
function Canvas:Tri(a, b, c, thick, color, transp, lit)
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then
		c, a = a, c
	elseif y > z and y > x then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local n = ac:Cross(ab)
	if n.Magnitude < 1e-4 then
		return
	end
	local right = n.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local h = math.abs(ab:Dot(up))
	solid(self, "Wedge", CFrame.fromMatrix((a + b) / 2, right, up, back), v3(thick, h, math.abs(ab:Dot(back))), color, transp, lit)
	solid(self, "Wedge", CFrame.fromMatrix((a + c) / 2, -right, up, -back), v3(thick, h, math.abs(ac:Dot(back))), color, transp, lit)
end

-- cartoon smoke ball: a dark ball with a lit cap (and optional hot spot) turned to light and camera
function Canvas:Puff(p, r, dark, light, cap, hot, squash)
	if r <= 0.02 then
		return
	end
	cap = cap or 0.9
	local size = v3(2, 2 * (squash or 1), 2) * r
	local dir = (v3(-0.55, 1, 0) + (self.cam - p).Unit * 0.5).Unit
	self:Egg(CFrame.new(p), size, dark)
	if cap > 0.7 then
		self:Egg(CFrame.new(p + dir * r * 0.3), size * cap, light)
	end
	if hot then
		self:Egg(CFrame.new(p + dir * r * 0.5), size * 0.7, hot)
	end
end

-- soft glow from stacked see-through balls, pushed back so it never covers what glows
function Canvas:Glow(p, r, color, strength)
	if strength <= 0.02 then
		return
	end
	p -= (self.cam - p).Unit * r
	for i = 1, 9 do
		self:Ball(p, r * 1.15 * i / 9, color, 1 - strength * 0.075)
	end
end

function Canvas:Light(p, color, range, brightness)
	local e = take(self, "Light")
	local pos = (self.cf * CFrame.new(p * self.s)).Position
	if e.last.pos ~= pos then
		e.last.pos = pos
		e.inst.Parent.Position = pos
	end
	set(e, "Color", color)
	set(e, "Range", math.min(range * self.s, 60))
	set(e, "Brightness", brightness)
	set(e, "Enabled", brightness > 0.01)
end

---------------------------------------------------------------- ribbons (Beams)

local sequences = setmetatable({}, { __mode = "k" })
local function solidSequence(color)
	local s = sequences[color]
	if not s then
		s = ColorSequence.new(color)
		sequences[color] = s
	end
	return s
end

local function point(self, p, tangent)
	local e = take(self, "Attachment")
	set(e, "CFrame", self.cf * basis(p * self.s, tangent))
	return e.inst
end

local function beam(self, a0, a1, curve, w0, w1, c0, c1, t0, t1, add, z, segments)
	local e = take(self, "Beam")
	set(e, "Attachment0", a0)
	set(e, "Attachment1", a1)
	set(e, "CurveSize0", curve * self.s)
	set(e, "CurveSize1", curve * self.s)
	set(e, "Width0", math.max(w0, 0) * self.s)
	set(e, "Width1", math.max(w1, 0) * self.s)
	set(e, "Segments", segments)
	set(e, "LightEmission", add)
	set(e, "ZOffset", z * self.s)
	local last = e.last
	if last.c0 ~= c0 or last.c1 ~= c1 then
		last.c0, last.c1 = c0, c1
		e.inst.Color = if c0 == c1 then solidSequence(c0) else ColorSequence.new(c0, c1)
	end
	if last.t0 ~= t0 or last.t1 ~= t1 then
		last.t0, last.t1 = t0, t1
		e.inst.Transparency = NumberSequence.new(t0, t1)
	end
	set(e, "Enabled", true)
end

-- straight tapered line. o: {c1, t0, t1, add, z}
function Canvas:Line(a, b, w0, w1, color, o)
	o = o or {}
	local d = b - a
	if d.Magnitude < 1e-3 or (w0 <= 0.002 and w1 <= 0.002) then
		return
	end
	local dir = d.Unit
	local t0 = o.t0 or 0
	beam(self, point(self, a, dir), point(self, b, dir), 0, w0, w1, color, o.c1 or color, t0, o.t1 or t0, o.add or 0, o.z or 0, 1)
end

-- smooth ribbon through a list of points. width is a number (tapers at both ends) or f(k) with k 0..1.
-- o: {c1, t0, t1, add, z}
function Canvas:Ribbon(pts, width, color, o)
	o = o or {}
	local n = #pts
	if n < 2 then
		return
	end
	local t0 = o.t0 or 0
	local t1 = o.t1 or t0
	if t0 >= 0.99 and t1 >= 0.99 then
		return
	end
	local function w(k)
		return if type(width) == "function" then width(k) else width * math.sin(math.pi * k)
	end
	local prev
	for i = 1, n do
		local d = pts[math.min(i + 1, n)] - pts[math.max(i - 1, 1)]
		local a = point(self, pts[i], if d.Magnitude > 1e-4 then d.Unit else Vector3.xAxis)
		if prev then
			local k0, k1 = (i - 2) / (n - 1), (i - 1) / (n - 1)
			local len = (pts[i] - pts[i - 1]).Magnitude
			local c1 = o.c1
			beam(self, prev, a, len / 3, w(k0), w(k1),
				if c1 then color:Lerp(c1, k0) else color, if c1 then color:Lerp(c1, k1) else color,
				U.lerp(t0, t1, k0), U.lerp(t0, t1, k1), o.add or 0, o.z or 0, 5)
		end
		prev = a
	end
end

-- circle or arc in the local XZ plane of cf. o: {from, to, taper, t0, add, z}
function Canvas:Ring(cf, r, width, color, o)
	o = o or {}
	local from, to = o.from or 0, o.to or 2 * math.pi
	local t0 = o.t0 or 0
	if r <= 0.02 or width <= 0.002 or t0 >= 0.99 or math.abs(to - from) < 0.01 then
		return
	end
	local n = math.max(o.taper and 4 or 1, math.ceil(math.abs(to - from) / (math.pi / 2) - 1e-3))
	local step = (to - from) / n
	local curve = KAPPA * math.tan(step / 4) * r
	local prev, sign = nil, if step < 0 then -1 else 1
	for i = 0, n do
		local a = from + step * i
		local tangent = cf:VectorToWorldSpace(v3(-math.sin(a), 0, math.cos(a))) * sign
		local at = point(self, cf * U.polar(a, r), tangent)
		if prev then
			local w0 = if o.taper then width * math.sin(math.pi * (i - 1) / n) else width
			local w1 = if o.taper then width * math.sin(math.pi * i / n) else width
			beam(self, prev, at, math.abs(curve), w0, w1, color, color, t0, t0, o.add or 0, o.z or 0, 10)
		end
		prev = at
	end
end

-- four-point sparkle that always faces the camera
function Canvas:Sparkle(p, size, color, o)
	if size <= 0.01 then
		return
	end
	o = o or {}
	local look = (self.cam - p).Unit
	local right = Vector3.yAxis:Cross(look).Unit
	local up = look:Cross(right)
	local lo = { add = o.add or 1, z = o.z or 0.3, t0 = o.t0 }
	local w = size * (o.fat or 0.16)
	for i, d in { up, -up, right, -right } do
		local len = if i < 3 then size else size * (o.wide or 0.75)
		self:Line(p - d * w * 0.3, p + d * len, w, 0, color, lo)
	end
end

-- chunky five-point star that faces the camera
function Canvas:Star(p, r, spin, color, edge)
	if r <= 0.05 then
		return
	end
	local look = (self.cam - p).Unit
	local right = Vector3.yAxis:Cross(look).Unit
	local up = look:Cross(right)
	local function at(i, rad, z)
		local a = spin + i * math.pi / 5
		return p + right * math.sin(a) * rad + up * math.cos(a) * rad + look * z
	end
	for i = 0, 8, 2 do
		for layer = 1, 2 do
			local k = if layer == 1 then 1.28 else 1
			local z = if layer == 1 then -0.12 * r else 0.05 * r
			local c = if layer == 1 then edge else color
			local tip, l, m = at(i, r * k, z), at(i - 1, r * 0.5 * k, z), at(i + 1, r * 0.5 * k, z)
			self:Tri(tip, l, m, 0.05, c)
			self:Tri(p + look * z, l, m, 0.05, c)
		end
	end
end

return Canvas
