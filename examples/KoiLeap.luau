-- Moonlight on water, a koi leaps through a crescent moon and dives back in.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local WHITE, ICE, CYAN = hex("F4FFFF"), hex("A8F4FF"), hex("35D3FF")
local BLUE, NAVY = hex("1478D8"), hex("0D3C8C")
local RED, DRED, GOLD, MOON = hex("E8301F"), hex("A3170F"), hex("FFC94A"), hex("FFF3CC")

local LEAP, DIVE = 0.62, 2.5

-- where the fish is on its arc, q 0..1 between leaving and re-entering the water
local function arc(q)
	return v3(-3.4 + q * 7.6 + math.sin(q * math.pi) * 0.6, -1.2 + 10.6 * 4 * q * (1 - q), math.sin(q * 3) * 1.2)
end

local function splash(c, at, t0, t, size)
	local k = (t - t0) / 0.95
	if k <= 0 or k >= 1 then
		return
	end
	local up = math.sin(math.pi * k ^ 0.55)
	for i = 1, 11 do
		local a = i / 11 * math.pi * 2 + 0.2
		local r = (0.8 + U.burst(k, 0, 1) * 3.4) * size
		local h = U.range(i, 1, 1.4, 5.4) * up * size
		local base = at + U.polar(a, r * 0.55, 0)
		local mid = at + U.polar(a, r * 0.9, h * 0.65)
		local tip = at + U.polar(a + 0.12, r * 1.4, h)
		local hook = at + U.polar(a + 0.28, r * 1.62, h * 0.82)
		c:Ribbon({ base, mid, tip, hook }, function(q) return (1 - q) ^ 0.8 * 2.7 * (1 - k * 0.75) * size end, BLUE, { c1 = CYAN })
		c:Ribbon({ base + v3(0, 0, 0.1), mid, tip, hook }, function(q) return (1 - q) ^ 0.8 * 1.3 * (1 - k) * size end, CYAN, { c1 = WHITE, z = 0.5 })
	end
	for i = 1, c:Count(26) do
		local s = U.range(i, 2, 0.7, 1.4)
		local q = k * s
		if q < 1 then
			local p = at + U.polar(i * 2.4, U.range(i, 3, 2, 6.5) * q * size, q * (1 - q) * U.range(i, 4, 12, 28) * size)
			c:Ball(p, 0.2 * (1 - q) * size, if i % 2 == 0 then WHITE else CYAN)
		end
	end
end

local function ripples(c, at, t0, t, life, n, reach, color)
	for i = 1, n do
		local k = (t - t0 - i * 0.07) / life
		if k > 0 and k < 1 then
			local r = U.burst(k, 0, 1) * reach * (i / n)
			local a = i * 1.7 + t * (0.6 + i * 0.1)
			c:Ring(CFrame.new(at + v3(0, 0.06, 0)), r, 0.14 * (1 - k) + 0.03, color, { from = a, to = a + 5.2, t0 = 0.15 + k * 0.8, add = 0.6 })
			c:Ring(CFrame.new(at + v3(0, 0.05, 0)), r * 1.05, 0.34 * (1 - k), BLUE, { from = a + 2, to = a + 4, taper = true, t0 = 0.3 + k * 0.6, add = 0.4 })
		end
	end
end

local function flare(c, at, k, color)
	if k <= 0.02 then
		return
	end
	c:Glow(at + v3(0, 0.5, 0), 5 * k, color, k)
	c:Ball(at, 1.4 * k, WHITE)
	c:Line(at, at + v3(0, 11 * k, 0), 0.9 * k, 0, WHITE, { add = 1, z = 1 })
	for s = -1, 1, 2 do
		c:Line(at, at + v3(s * 13 * k, 0, 0), 0.8 * k, 0, color, { add = 1, z = 1 })
		c:Line(at, at + v3(s * 7 * k, 0, 0), 0.5 * k, 0, WHITE, { add = 1, z = 1.2 })
	end
end

local function koi(c, q, t)
	local function spine(s) -- s 0 = nose, 1 = root of the tail
		local p = arc(q - s * 0.22)
		return p + v3(0, 0, math.sin(t * 13 - s * 4) * 0.4 * s)
	end
	local function frame(s)
		local p = spine(s)
		local d = (spine(s - 0.03) - spine(s + 0.03)).Unit
		local up = v3(-d.Y, d.X, 0)
		up = if up.Magnitude > 0.01 then up.Unit else Vector3.yAxis
		return CFrame.fromMatrix(p, d, up, d:Cross(up)), p
	end
	local girth = { 0.7, 1.1, 1.36, 1.46, 1.42, 1.28, 1.08, 0.88, 0.68, 0.5, 0.36 }
	local n = #girth
	for i = 1, n do
		local s = (i - 1) / (n - 1)
		local cf = frame(s)
		local g = girth[i]
		c:Egg(cf, v3(2.1, g * 1.9, g * 1.45), if i >= 9 then CYAN else WHITE, 0, true)
		-- red saddle markings on the back
		if i <= 2 or i == 4 or i == 5 or i == 7 then
			c:Egg(cf * CFrame.new(0, g * 0.26, 0), v3(2, g * 1.55, g * 1.52), if i % 2 == 0 then RED else DRED:Lerp(RED, 0.6), 0, true)
		elseif i == 6 or i == 8 then
			c:Egg(cf * CFrame.new(0, g * 0.3, 0), v3(1.3, g * 1.45, g * 1.5), BLUE, 0, true)
		end
		-- scale glints
		if i >= 3 and i <= 9 then
			c:Ring(cf * CFrame.Angles(0, 0, math.pi / 2), g * 0.86, 0.1, if i % 2 == 0 then GOLD else CYAN, { from = 0.5, to = 2.4, taper = true, z = 0.35 })
		end
	end
	local head = frame(0.05)
	for s = -1, 1, 2 do
		c:Ball(head * v3(0.35, 0.12, s * 0.62), 0.27, GOLD)
		c:Ball(head * v3(0.4, 0.12, s * 0.74), 0.19, hex("081018"))
		c:Ribbon({ head * v3(0.8, -0.2, s * 0.2), head * v3(1.3, -0.5, s * 0.5), head * v3(1, -1, s * 0.8) }, function(k) return 0.12 * (1 - k) end, WHITE)
	end
	c:Ring(head * CFrame.new(0.1, 0.55, 0.45) * CFrame.Angles(math.pi / 2, 0, 0), 0.32, 0.16, GOLD, { from = 1.4, to = 4.9, taper = true, z = 0.6 })

	-- flowing fins: a fan of tapered ribbons, dark at the root and white at the tips
	local function fin(s, y, z, dx, dy, dz, len, rays, w)
		local cf = frame(s)
		for r = 0, rays - 1 do
			local f = r / math.max(rays - 1, 1) - 0.5
			local d = v3(dx, dy + f * 0.9, dz).Unit
			local flow = math.sin(t * 12 + r + s * 5) * 0.3
			local a = v3(-0.2, y, z)
			c:Ribbon({ cf * a, cf * (a + d * len * 0.5 + v3(0, flow * 0.4, flow)), cf * (a + d * len + v3(-0.3, f * 0.8 - flow * 0.4, -flow)) },
				function(k) return w * math.sin(math.pi * (0.25 + k * 0.75)) end, if r % 2 == 0 then BLUE else CYAN, { c1 = WHITE, z = 0.1 * r })
		end
	end
	fin(0.3, -0.7, 0.6, -0.8, -0.9, 0.35, 2.5, 4, 0.75)
	fin(0.3, -0.7, -0.6, -0.8, -0.9, -0.35, 2.3, 4, 0.75)
	fin(0.45, 1, 0, -1, 0.75, 0, 1.8, 4, 0.65)
	fin(0.72, -0.5, 0.2, -1, -0.8, 0.1, 1.5, 3, 0.5)
	fin(1, 0.1, 0, -1, 0.75, 0.15, 3.9, 5, 0.95)
	fin(1, -0.1, 0, -1, -0.75, -0.15, 3.7, 5, 0.95)
end

return {
	Duration = 4.9,
	Cues = { Leap = 0.62, Splash = 2.5 },
	Draw = function(c, t)
		for _, at in { LEAP, DIVE } do
			if t > at then
				c:Shake(0.3 * (1 - U.ramp(t, at, at + 0.35)))
			end
		end
		local enter, exit = v3(-2.8, 0, 0), v3(3.9, 0, 0.3)

		-- calm start: a ring opens, then snaps shut
		local intro = U.window(t, 0.05, 0.25, 0.45, 0.6)
		c:Ring(CFrame.new(enter + v3(0, 0.06, 0)), 4.4 * U.ramp(t, 0, 0.25) * (1 - 0.7 * U.ramp(t, 0.32, 0.55)), 0.14, ICE, { t0 = 1 - intro, add = 0.8 })
		c:Sparkle(enter + v3(0, 1.2, 0), 1.7 * intro, WHITE)
		flare(c, enter, U.window(t, 0.42, 0.62, 0.64, 0.95), CYAN)
		c:Light(enter + v3(0, 4, 5), CYAN, 30, 3 * U.window(t, 0.4, 0.6, 1.2, 2))
		splash(c, enter, LEAP, t, 1)
		ripples(c, enter, LEAP, t, 1.5, 7, 7.5, ICE)

		-- moon behind the top of the jump
		local moon = U.window(t, 1.15, 1.5, 1.8, 2.1)
		if moon > 0.02 then
			local cf = CFrame.new(2.4, 8, -3.5) * CFrame.Angles(math.pi / 2, 0, 0)
			local turn = 2.2 + t * 1.1
			c:Glow(v3(2.4, 8, -4), 6 * moon, hex("4B7BFF"), moon * 0.45)
			c:Ring(cf, 5, 1.05 * moon, MOON, { from = turn, to = turn + 3.7 * moon, taper = true, add = 0.3 })
			c:Ring(cf, 5.5, 0.07, GOLD, { t0 = 1 - moon * 0.8, add = 0.5 })
			for i = 1, 7 do
				c:Sparkle(cf * U.polar(i * 0.9 + t * 0.4, 5.5), 0.65 * moon * math.abs(math.sin(t * 6 + i)), WHITE)
			end
		end

		-- the fish
		local q = (t - LEAP) / (DIVE - LEAP)
		if q > 0 and q < 1.22 then
			-- hangs for a moment at the top
			local e = q + math.sin(q * math.pi * 2) * 0.05
			koi(c, e, t)
			-- streams of water spiralling after it
			for i = 0, 3 do
				local pts = {}
				for j = 0, 9 do
					local k = j / 9
					local qq = e - 0.2 - k * (0.3 + i * 0.04)
					local a = k * 6 + i * 1.26 - t * 3
					local r = 1.8 + k * (2 + i * 0.5)
					pts[j + 1] = arc(math.max(qq, -0.02)) + v3(math.cos(a) * r * 0.8, math.sin(a) * r * 0.45 + k * 0.6, math.sin(a) * r - 1.5)
				end
				local fade = U.window(q, 0.05, 0.25, 0.75, 1.05)
				local thin = i >= 2
				c:Ribbon(pts, function(k) return (if thin then 0.16 else 1.5) * math.sin(math.pi * k) * fade end,
					if thin then WHITE else CYAN, { c1 = if thin then ICE else BLUE, t0 = if thin then 0 else 0.2, t1 = 0.3 })
				if not thin then
					c:Ribbon(pts, function(k) return 0.45 * math.sin(math.pi * k) * fade end, WHITE, { c1 = ICE, z = 0.5 })
				end
			end
			for i = 1, c:Count(22) do
				local k = (t * 1.3 + U.rnd(i, 5)) % 1
				local p = arc(math.max(e - k * 0.4, 0)) + v3(U.range(i, 6, -1.6, 1.6), U.range(i, 7, -1, 1) - k * 2, U.range(i, 8, -1, 1.5))
				if p.Y > 0 then
					c:Ball(p, 0.13 * (1 - k), if i % 4 == 0 then GOLD else ICE)
				end
			end
			c:Light(arc(e) + v3(0, 2, 6), hex("CFEFFF"), 22, 1.8)
		end

		-- the dive
		flare(c, exit, U.window(t, DIVE - 0.12, DIVE, DIVE + 0.05, DIVE + 0.4), CYAN)
		c:Light(exit + v3(0, 4, 5), CYAN, 30, 3 * U.window(t, DIVE - 0.1, DIVE, DIVE + 0.3, DIVE + 1.2))
		splash(c, exit, DIVE - 0.02, t, 1.15)
		splash(c, exit, DIVE + 0.2, t, 0.6)
		ripples(c, exit, DIVE, t, 1.9, 10, 9, ICE)

		-- quiet end: the moon's reflection
		local calm = U.window(t, 3.45, 3.85, 4.2, 4.75)
		if calm > 0.02 then
			c:Ring(CFrame.new(exit + v3(0, 1.8, 0)) * CFrame.Angles(math.pi / 2, 0, 0), 1.3, 0.3 * calm, MOON, { from = -0.6, to = 3, taper = true, add = 0.4 })
			c:Ring(CFrame.new(exit + v3(0, 0.06, 0)), 2 + 2.6 * U.ramp(t, 3.4, 4.4), 0.12, MOON, { t0 = 1 - calm, add = 0.6 })
			c:Sparkle(exit + v3(0, 1, 0.5), 1.4 * calm, WHITE)
			for i = 1, 9 do
				local w = U.range(i, 9, 0.4, 1.4) * calm * math.abs(math.sin(t * 3 + i))
				c:Line(exit + v3(-w, 0.06, -i * 1.1), exit + v3(w, 0.06, -i * 1.1), 0.1, 0, ICE, { t0 = 0.4, add = 1 })
			end
		end
	end,
}
