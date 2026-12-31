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

function Canvas.new()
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
	host.Parent = folder
	return setmetatable({
		folder = folder,
		host = host,
		origin = CFrame.new(),
		scale = 1,
		detail = 1,
		life = 1, -- looping effects: 0 to 1 while starting, 1 to 0 while finishing
		cf = CFrame.new(),
		s = 1,
		cam = v3(0, 0, 50),
		pools = {},
		used = {},
		seen = {},
		moveParts = {},
		moveCFs = {},
	}, Canvas)
end

-- start a new effect on this canvas
function Canvas:Wake(origin: CFrame, scale: number, parent: Instance, detail: number)
	self.origin, self.scale, self.detail = origin, scale, detail
	self.target, self.life = nil, 1
	if self.folder.Parent ~= parent then
		self.folder.Parent = parent
	end
end

-- hide everything and wait for the next effect
function Canvas:Rest()
	table.clear(self.used)
	self.moveParts, self.moveCFs = {}, {}
	self:Finish()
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

function Canvas:Begin(cameraWorldPosition: Vector3, screen, near: number)
	self.screen, self.near = screen, near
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
	local n = if self.detail < 0.7 then 5 else 9
	for i = 1, n do
		-- outer shells are the faintest, so the halo has no visible rim
		self:Ball(p, r * 1.25 * i / n, color, 1 - strength * 1.5 / n * (n + 0.6 - i) / n)
	end
end

function Canvas:Light(p, color, range, brightness)
	if self.detail < 0.5 then
		return
	end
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

---------------------------------------------------------------- ready-made shapes
-- pal is a palette: { dark, main, light, hot }. Each shape stacks the four for depth.

-- how many of something to draw; fewer on slow devices. Use it for every loop of small things.
function Canvas:Count(n)
	return math.max(1, math.ceil(n * self.detail))
end

-- the point given as option To, in this effect's space, or the fallback
function Canvas:Target(fallback)
	return self.target or fallback
end

-- ribbon in four layers. width as in Ribbon. o: {z, add, layers = {1, 2, 4} for fewer}
function Canvas:Flow(pts, width, pal, o)
	o = o or {}
	local z = o.z or 0
	local function w(k)
		return if type(width) == "function" then width(k) else width * math.sin(math.pi * k)
	end
	local layers = o.layers or if self.detail < 0.6 then { 1, 2, 4 } else { 1, 2, 3, 4 }
	local size = { 1, 0.7, 0.4, 0.16 }
	for _, i in layers do
		self:Ribbon(pts, function(k) return w(k) * size[i] end, pal[i], { z = z + i * 0.35, add = if i == 4 then o.add or 0.4 else 0 })
	end
end

-- trail of something that moves: at(q) gives its position, drawn from q0 (old, thin) to q1 (now, wide)
function Canvas:Trail(at, q0, q1, width, pal, o)
	if q1 - q0 < 1e-3 then
		return
	end
	local pts = {}
	for i = 0, 9 do
		pts[i + 1] = at(U.lerp(q0, q1, i / 9))
	end
	self:Flow(pts, function(k) return width * k ^ 0.8 * math.min((1 - k) * 9, 1) end, pal, o)
end

-- blade swing: a crescent in cf's XZ plane from angle a0 (old end) to a1 (blade). Sharp outside edge.
function Canvas:Slash(cf, r, width, a0, a1, pal, o)
	if width <= 0.02 or math.abs(a1 - a0) < 0.03 then
		return
	end
	o = o or {}
	local n = math.clamp(math.ceil(math.abs(a1 - a0) / (if self.detail < 0.6 then 0.4 else 0.27)), 3, 15)
	local size = { 1, 0.74, 0.42, 0.13 }
	local function shape(k) -- thickest close to the blade
		return math.sin(math.pi * k ^ 1.7)
	end
	for i = 1, 4 do
		local pts = {}
		for j = 0, n do
			local k = j / n
			pts[j + 1] = cf * U.polar(U.lerp(a0, a1, k), r - width * shape(k) * size[i] / 2)
		end
		self:Ribbon(pts, function(k) return width * shape(k) * size[i] end, pal[i], { z = (o.z or 0) + i * 0.8 + width * (1 - size[i]) / 2, add = if i == 4 then 0.6 else 0, t0 = o.t0 })
	end
end

-- lightning from a to b. o: {seed, rough, n, branches}. Change the seed about 15 times a second to flicker.
function Canvas:Bolt(a, b, width, pal, o)
	if width <= 0.02 then
		return
	end
	o = o or {}
	local seed, n = o.seed or 1, o.n or 7
	local rough = o.rough or (b - a).Magnitude * 0.09
	local pts = {}
	for i = 0, n do
		local k = i / n
		local wild = rough * math.sin(math.pi * k) ^ 0.5 * 2
		pts[i + 1] = a:Lerp(b, k) + v3(U.rnd(i, seed) - 0.5, (U.rnd(i, seed + 3) - 0.5) * 0.5, U.rnd(i, seed + 7) - 0.5) * wild
	end
	local size = { 1.6, 1, 0.6, 0.32 }
	for i = 1, 4 do
		for j = 1, n do
			local w = width * size[i]
			self:Line(pts[j], pts[j + 1], w, w * (if j == n then 0.6 else 1), pal[i], { z = i * 0.4, t0 = if i == 1 then 0.4 else 0, add = if i == 4 then 0.5 else 0 })
		end
	end
	for i = 1, o.branches or 0 do
		local from = pts[2 + (i * 2) % (n - 1)]
		local side = v3(U.rnd(i, seed + 11) - 0.5, U.rnd(i, seed + 12) - 0.5, U.rnd(i, seed + 13) - 0.5) * (b - a).Magnitude * 0.55
		local to = from + side + (b - a) * 0.12
		local mid = from:Lerp(to, 0.5) + side:Cross((b - a).Unit) * 0.2
		for l = 2, 4, 2 do
			self:Line(from, mid, width * size[l] * 0.6, width * size[l] * 0.35, pal[l], { z = l * 0.3 })
			self:Line(mid, to, width * size[l] * 0.35, 0, pal[l], { z = l * 0.3 })
		end
	end
end

-- faceted spike (ice, crystal, stone) from base to tip. sides 4-6. o: {spin, lit, waist 0-1}
function Canvas:Crystal(base, tip, r, pal, o)
	local d = tip - base
	if r <= 0.03 or d.Magnitude < 0.05 then
		return
	end
	o = o or {}
	local cf = basis(base, d.Unit)
	local n = o.sides or (if self.detail < 0.6 then 4 else 5)
	local h = d.Magnitude
	local waist = o.waist or 0.62
	local light = (v3(-0.5, 0.9, 0.35)).Unit
	local shades = { pal[1], pal[2], pal[2], pal[3], pal[4] }
	local function at(i, x, rad)
		local a = i / n * 2 * math.pi + (o.spin or 0)
		return cf * v3(x, math.cos(a) * rad, math.sin(a) * rad)
	end
	for i = 1, n do
		local a, b = at(i, 0, r * 0.75), at(i + 1, 0, r * 0.75)
		local p, q = at(i, h * waist, r), at(i + 1, h * waist, r)
		local out = ((p + q) / 2 - (base + d * waist)).Unit
		if out:Dot(self.cam - (p + q) / 2) < -0.1 * r and out:Dot(self.cam - tip) < 0 then
			continue -- faces turned away cost parts and are never seen
		end
		local shade = out:Dot(light)
		local side = shades[math.clamp(math.floor(3 + shade * 2.4), 1, 4)]
		local top = shades[math.clamp(math.floor(4 + shade * 2.2), 1, 5)]
		self:Tri(a, b, q, 0.05, side, o.t, o.lit)
		self:Tri(a, q, p, 0.05, side, o.t, o.lit)
		self:Tri(p, q, tip, 0.05, top, o.t, o.lit)
	end
end

-- one licking flame. phase: a number that grows with time, different for every flame
function Canvas:Flame(base, dir, len, width, pal, phase, o)
	if len <= 0.05 or width <= 0.03 then
		return
	end
	local side = dir:Cross((self.cam - base).Unit)
	side = if side.Magnitude > 0.01 then side.Unit else Vector3.xAxis
	local pts = {}
	for i = 0, 4 do
		local k = i / 4
		pts[i + 1] = base + dir * len * k + side * math.sin(phase - k * 4) * len * 0.16 * k
	end
	o = o or {}
	self:Flow(pts, function(k) return width * 1.25 * math.sin(math.pi * k ^ 0.6) * (1 - k * 0.35) end, pal, { z = o.z, add = o.add, layers = o.layers or { 1, 2, 4 } })
end

-- thrown chips that fly up and fall. k 0..1 is their life. o: {lit, seed, up, size, glow}
function Canvas:Debris(p, n, k, reach, color, o)
	if k <= 0 or k >= 1 then
		return
	end
	o = o or {}
	local seed = o.seed or 0
	for i = 1, self:Count(n) do
		local life = k * U.range(i, seed + 1, 1, 1.6)
		if life < 1 then
			local out = U.burst(life, 0, 1.3) * reach * U.range(i, seed + 2, 0.45, 1)
			local y = life * (1 - life) * 4 * (o.up or reach * 0.7) * U.range(i, seed + 3, 0.3, 1)
			local s = (o.size or 0.6) * U.range(i, seed + 4, 0.5, 1.2) * (1 - life * life)
			self:Wedge(CFrame.new(p + U.polar(i * 2.4 + seed, out, y)) * CFrame.Angles(life * 9 + i, i, life * 7), v3(s * 0.7, s, s * 1.2), color, 0, o.lit)
		end
	end
end

-- glowing cracks in the ground. grow 0..1 opens them, heat 1..0 closes them
function Canvas:Cracks(p, n, len, width, grow, heat, pal, seed)
	if grow <= 0.01 or heat <= 0.02 then
		return
	end
	seed = seed or 0
	for i = 1, n do
		local a = i / n * 2 * math.pi + U.rnd(i, seed + 1) * 0.6
		local reach = len * U.range(i, seed + 2, 0.55, 1) * grow
		local from = p + v3(0, 0.08, 0)
		for j = 1, 4 do
			a += (U.rnd(i * 5 + j, seed + 3) - 0.5) * 0.9
			local to = from + U.polar(a, reach / 4)
			local w0, w1 = width * heat * ((5 - j) / 4) ^ 0.8, width * heat * ((4 - j) / 4) ^ 0.8
			self:Line(from, to, w0, w1, pal[2], { z = 0.1 })
			self:Line(from, to, w0 * 0.45, w1 * 0.45, pal[4], { z = 0.35 })
			from = to
		end
	end
end

-- smoke puff that is eaten away like in hand-drawn effects: ball, then a crescent that thins out. gone 0..1
function Canvas:Smoke(p, r, gone, dark, light, hot, squash)
	if gone >= 1 or r <= 0.03 then
		return
	end
	if gone < 0.45 then
		self:Puff(p, r * (1 - gone * 0.35), dark, light, 0.9 - gone * 0.15, hot, squash)
		return
	end
	local k = (gone - 0.45) / 0.55
	local look = (self.cam - p).Unit
	local right = Vector3.yAxis:Cross(look).Unit
	local up = look:Cross(right)
	local turn = p.X * 3.1 + p.Y * 1.7 + k * 1.2
	local pts = {}
	for i = 0, 5 do
		local a = turn + (i / 5 - 0.5) * (3.6 - k * 1.4)
		pts[i + 1] = p + (right * math.cos(a) + up * math.sin(a) * (squash or 1)) * r * (0.6 + k * 0.25)
	end
	self:Ribbon(pts, r * 0.95 * (1 - k), dark)
	self:Ribbon(pts, r * 0.45 * (1 - k), light, { z = 0.3 })
end

---------------------------------------------------------------- the whole screen
-- Weaker with distance, off for players who chose reduced motion. Keep them short and only on hits.

-- strength in studs: 0.3 light hit, 1 heavy, 2 ultimate
function Canvas:Shake(strength)
	if self.screen then
		self.screen.shake = math.max(self.screen.shake, strength * self.near)
	end
end

-- degrees of field of view: negative pulls in before a hit, positive kicks out on it
function Canvas:Zoom(degrees)
	if self.screen and math.abs(degrees) * self.near > math.abs(self.screen.zoom) then
		self.screen.zoom = degrees * self.near
	end
end

-- brightens the whole screen for a moment, 0-0.6
function Canvas:Flash(color, strength)
	if self.screen and strength * self.near > self.screen.flash then
		self.screen.flash, self.screen.color = strength * self.near, color
	end
end

-- darkens the world so the effect stands out, 0-0.8
function Canvas:Dim(strength)
	if self.screen then
		self.screen.dim = math.max(self.screen.dim, strength * self.near)
	end
end

return Canvas
