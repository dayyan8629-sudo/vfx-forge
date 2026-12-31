-- Backdrops and camera angles for the demo, one per effect. Not needed in your own game.
-- An effect without an entry in List uses its own Preview table, see Stages.Get.
local v3 = Vector3.new
local hex = function(s)
	return Color3.fromHex(s)
end

local function part(parent, cf, size, color, neon, class, shape)
	local p = Instance.new(class or "Part")
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

local function room(parent, floor, wall)
	part(parent, CFrame.new(0, -0.5, 0), v3(400, 1, 400), floor)
	for i = 0, 3 do
		part(parent, CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 60, -110), v3(230, 240, 1), wall, true)
	end
end

local function disc(parent, x, y, z, r, color, neon)
	part(parent, CFrame.new(x, y, z) * CFrame.Angles(0, 0, math.pi / 2), v3(0.04, r * 2, r * 2), color, neon, nil, Enum.PartType.Cylinder)
end

local function dark(parent)
	room(parent, hex("2A2D38"), hex("14151B"))
end

local Stages = {}

-- eye and look: the camera. at: where on the stage the effect plays
Stages.List = {
	GraveRise = { eye = v3(0, 7, 31), look = v3(0, 5, 0), ambient = hex("5A5F6E"), sun = 0.7, build = dark },
	VoidBeam = { eye = v3(0, 6.5, 30), look = v3(1, 3.6, 0), at = v3(-12, 0, 0), ambient = hex("50525E"), sun = 0.5, build = dark },
	SmokeBloom = { eye = v3(0, 8, 27), look = v3(0, 4.4, 0), ambient = hex("50525E"), sun = 0.5, build = dark },
	EclipseDragon = {
		eye = v3(-2, 7.5, 32), look = v3(-2, 6.4, 0), ambient = hex("4A4270"), sun = 0.6,
		build = function(parent)
			room(parent, hex("1E1836"), hex("1C1440"))
			for i = 1, 26 do
				local x = (i - 13.5) * 9
				local h = 3 + (math.sin(i * 12.9) + 1) * 4
				part(parent, CFrame.new(x, h * 0.2, -42 - (i % 4) * 9) * CFrame.Angles(0.2, i, 0.25 * math.sin(i)), v3(13, h, 9), hex("2C2350"), false, "WedgePart")
			end
			for i = 1, 16 do
				local a = i * 0.9
				part(parent, CFrame.new(math.cos(a) * (15 + i), 0.2, math.sin(a) * 12 - 6) * CFrame.Angles(0.2, a, 0.3), v3(4, 1.2, 2.4), hex("2A2149"))
			end
		end,
	},
	KoiLeap = {
		eye = v3(0, 13, 27), look = v3(0.4, 4.2, 0), ambient = hex("5C74B8"), sun = 0.8,
		build = function(parent)
			room(parent, hex("0C2150"), hex("0A1A44"))
			for i = 1, 60 do
				local x, z = (math.sin(i * 78.2) * 43758 % 1 - 0.5) * 110, -(math.sin(i * 12.7) * 9631 % 1) * 75 + 16
				part(parent, CFrame.new(x, 0.01, z), v3(5 + i % 5 * 2, 0.03, 0.16), hex("16387A"), true)
			end
			for i = 1, 9 do
				local x, z = (i - 5) * 5.4 + math.sin(i * 5) * 2, if i % 2 == 0 then -13 - i else 8.5 + math.sin(i * 3) * 2
				disc(parent, x, 0.03, z, 1.3 + i % 3 * 0.35, hex("123A3C"))
				if i % 3 ~= 1 then
					for j = 0, 5 do
						part(parent, CFrame.new(x, 0.45, z) * CFrame.Angles(0, j * 1.047, 0) * CFrame.Angles(0.7, 0, 0) * CFrame.new(0, 0.3, 0),
							v3(0.35, 0.8, 0.12), hex("F2A08A"))
					end
				end
			end
		end,
	},
	ToonBoom = {
		eye = v3(0, 21, 25), look = v3(0, 2.4, 0), ambient = hex("B4B6CC"), sun = 1.6,
		build = function(parent)
			room(parent, hex("A9ACC4"), hex("A9ACC4"))
			for i = -9, 9 do
				part(parent, CFrame.new(i * 5, 0.01, -10), v3(0.07, 0.03, 90), hex("9497B2"))
				part(parent, CFrame.new(0, 0.01, i * 5 - 10), v3(100, 0.03, 0.07), hex("9497B2"))
			end
			for sx = -1, 1, 2 do
				for sz = -1, 1, 2 do
					part(parent, CFrame.new(sx * 9, 0.03, sz * 7 - 1.5), v3(3, 0.04, 0.4), hex("F4F5FF"))
					part(parent, CFrame.new(sx * 10.3, 0.03, sz * 6 - 1.5), v3(0.4, 0.04, 2.4), hex("F4F5FF"))
				end
				part(parent, CFrame.new(sx * 19, 1.5, 5), v3(5, 3, 12), hex("B9BCD4"))
				part(parent, CFrame.new(sx * 16, 1.5, 13) * CFrame.Angles(0, -sx * 0.8, 0), v3(5, 3, 8), hex("B9BCD4"))
				part(parent, CFrame.new(sx * 12, 1.5, -21), v3(9, 3, 4), hex("B9BCD4"))
				part(parent, CFrame.new(sx * 24, 1.2, -12) * CFrame.Angles(0, 0.8, 0), v3(4, 2.4, 4), hex("9DA0BD"))
			end
		end,
	},
	StarWarp = {
		eye = v3(0, 14, 27), look = v3(0, 4.2, 0), at = v3(-7.5, 0, 0), ambient = hex("7A6CB0"), sun = 1.1,
		build = function(parent)
			room(parent, hex("2B2257"), hex("1E1842"))
			for i = 0, 71 do
				local a = i / 72 * 2 * math.pi
				part(parent, CFrame.new(math.cos(a) * 19, 0.02, math.sin(a) * 15 - 1) * CFrame.Angles(0, -math.atan2(math.cos(a) * 15, -math.sin(a) * 19), 0),
					v3(1.6, 0.05, 1), if i % 6 == 0 then hex("C9B8FF") elseif math.cos(a) < 0 then hex("35508F") else hex("86407F"))
			end
			for _, x in { -7.5, 7.5 } do
				disc(parent, x, 0.01, 0, 4.6, hex("5B5796"))
				disc(parent, x, 0.02, 0, 4.35, hex("1D173F"))
			end
		end,
	},
}

-- Preview = { Eye, Look, At, Floor, Wall, Ambient, Sun, Dummy } in an effect module, all optional
function Stages.Get(name, effect)
	local own = effect.Preview
	if not own then
		return Stages.List[name] or Stages.Get(name, { Preview = {} })
	end
	local at = own.At or Vector3.zero
	return {
		eye = own.Eye or v3(0, 9, 30),
		look = own.Look or v3(0, 4, 0),
		at = at,
		ambient = own.Ambient or hex("5A5F6E"),
		sun = own.Sun or 0.7,
		build = function(parent)
			room(parent, own.Floor or hex("2A2D38"), own.Wall or hex("14151B"))
			if own.Dummy then
				-- a grey 5-stud character, to judge size and to show who casts or gets hit
				for _, d in own.Dummy do
					local grey = hex("9A9FAE")
					for _, b in {
						{ v3(0, 4.5, 0), v3(1.2, 1, 1) }, { v3(0, 3, 0), v3(2, 2, 1) },
						{ v3(-1.5, 3, 0), v3(1, 2, 1) }, { v3(1.5, 3, 0), v3(1, 2, 1) },
						{ v3(-0.5, 1, 0), v3(1, 2, 1) }, { v3(0.5, 1, 0), v3(1, 2, 1) },
					} do
						part(parent, CFrame.new(d + b[1]), b[2] * 0.97, grey)
					end
				end
			end
		end,
	}
end

return Stages
