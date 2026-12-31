-- A black sun rises, a fire dragon circles it, swallows it and everything explodes.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local CREAM, YELLOW, ORANGE = hex("FFF6C0"), hex("FFD23A"), hex("FF8A14")
local EMBER, RUST, SOOT = hex("E8430C"), hex("8E2A12"), hex("3A1719")
local GOLD, BLACK, RED = hex("FFD98A"), hex("0A0508"), hex("FF3B2E")

local SUN = v3(0, 7.6, 0)

-- the dragon's road: out of the rocks, along the ground to the left, up and over to the sun
local function road(q)
	local a = -0.55 - q * 4.55
	local dip = U.ramp(q, 0.84, 1.2) -- never quite 1, so the road always has a direction
	local p = v3(-5.6 + math.cos(a) * 7.4, 7.4 + math.sin(a) * 6.3, 1.4 * math.sin(q * 3) - 0.2)
	return p:Lerp(SUN + v3(-0.6, 0.2, 0.4), dip)
end

local function flame(c, a, dir, len, w, color, z, sway)
	local side = v3(-dir.Y, dir.X, 0)
	c:Ribbon({ a, a + dir * len * 0.5 + side * sway * len * 0.25, a + dir * len + side * sway * len * -0.12 },
		function(k) return w * (1 - k) end, color, { z = z })
end

-- drawn looking along +X, layered towards the camera
local function dragonHead(c, t, open)
	local function shape(pts, color, z)
		for i = 3, #pts do
			c:Tri(pts[1] + v3(0, 0, z), pts[i - 1] + v3(0, 0, z), pts[i] + v3(0, 0, z), 0.12, color)
		end
	end
	-- mane and horns
	for i = 0, 8 do
		local a = 1.5 + i * 0.42
		local w = math.sin(t * 22 + i * 1.7) * 0.6
		flame(c, v3(-0.7, 0.1, -0.2), v3(math.cos(a), math.sin(a), 0), 2.7 + (i % 3) * 0.6, 1.25, if i % 2 == 0 then EMBER else ORANGE, 0, w)
	end
	for i = 0, 1 do
		c:Ribbon({ v3(-0.2, 0.7, 0.2), v3(-1.5, 1.75 + i * 0.25, 0.2), v3(-3.2, 1.9 + i * 0.9, 0.2), v3(-4, 2.6 + i, 0.2) },
			function(k) return 0.5 * (1 - k) end, if i == 0 then YELLOW else ORANGE, { z = 0.4 })
	end
	-- lower jaw
	c:With(CFrame.new(-0.3, -0.35, 0) * CFrame.Angles(0, 0, -open), 1, function()
		shape({ v3(-0.5, 0.3, 0), v3(2.5, 0.1, 0), v3(2.7, -0.22, 0), v3(1.2, -0.62, 0), v3(-0.6, -0.75, 0) }, EMBER, 0)
		shape({ v3(-0.3, 0.2, 0), v3(2.3, 0.05, 0), v3(1.1, -0.38, 0), v3(-0.3, -0.45, 0) }, YELLOW, 0.16)
		for i = 0, 2 do
			local x = 2.25 - i * 0.55
			shape({ v3(x - 0.14, 0.05, 0), v3(x + 0.12, 0.05, 0), v3(x + 0.06, 0.6 - i * 0.12, 0) }, CREAM, 0.24)
		end
		flame(c, v3(0.3, -0.5, 0), v3(-0.6, -0.8, 0), 1.5, 0.5, ORANGE, 0.2, math.sin(t * 19))
	end)
	-- skull and snout
	shape({ v3(-1.1, -0.5, 0), v3(-1.1, 0.9, 0), v3(0.2, 1.35, 0), v3(1.2, 0.75, 0), v3(2.6, 0.7, 0), v3(3.3, 0.25, 0), v3(3.1, -0.15, 0), v3(0.6, -0.25, 0) }, EMBER, 0)
	shape({ v3(-0.8, -0.3, 0), v3(-0.7, 0.75, 0), v3(0.2, 1.05, 0), v3(1.2, 0.52, 0), v3(2.5, 0.5, 0), v3(2.9, 0.2, 0), v3(0.6, -0.08, 0) }, ORANGE, 0.16)
	shape({ v3(-0.6, 0.35, 0), v3(0.2, 0.85, 0), v3(1.1, 0.42, 0), v3(2.4, 0.36, 0), v3(0.7, 0.1, 0) }, YELLOW, 0.24)
	shape({ v3(0.35, 0.4, 0), v3(0.75, 0.72, 0), v3(1.15, 0.42, 0) }, BLACK, 0.34)
	c:Ball(v3(0.78, 0.5, 0.42), 0.1, CREAM)
	c:Ball(v3(2.85, 0.32, 0.2), 0.12, RUST)
	for i = 0, 3 do
		local x = 2.95 - i * 0.55
		shape({ v3(x - 0.14, -0.08, 0), v3(x + 0.12, -0.08, 0), v3(x + 0.04, -0.72 + i * 0.13, 0) }, CREAM, 0.24)
	end
	-- whiskers
	for i = 0, 1 do
		local s = 1 - i * 2
		c:Ribbon({ v3(2.8, 0.3, 0.3), v3(3.3, 0.9 * s, 0.3), v3(2.2, 1.6 * s + math.sin(t * 9) * 0.3, 0.3), v3(0.8, 2 * s + math.sin(t * 9 + 1) * 0.4, 0.3) },
			function(k) return 0.16 * (1 - k) end, GOLD, { z = 0.6 })
	end
end

return {
	Duration = 3.9,
	Cues = { Hit = 1.95 },
	Hold = { { 2, 0.07 } },
	Draw = function(c, t)
		local BOOM = 1.95
		local sun = U.pop(t, 0.12, 0.55) * (1 - U.ramp(t, 1.78, 1.9))
		local after = t - BOOM
		if after > 0 then
			c:Shake(1.5 * (1 - U.ramp(after, 0.05, 0.7)))
			c:Flash(CREAM, 0.4 * (1 - U.ramp(after, 0, 0.14)))
			c:Zoom(6 * (1 - U.ramp(after, 0, 0.35)))
		end

		-- rocks: burst up under the sun, glow red after the blast
		local rocks = U.pop(t, 0, 0.3) * (1 - U.ramp(t, 3.5, 3.85))
		local hot = math.max(U.window(t, 0, 0.3, 0.5, 1), U.window(t, 1.75, 2, 2.7, 3.5))
		for i = 1, c:Count(18) do
			local a = i * 2.4
			local r = U.range(i, 1, 0.3, 2.3)
			local h = U.range(i, 2, 1.2, 3) * (1.25 - r * 0.25)
			c:Wedge(CFrame.new(U.polar(a, r, h * 0.35 * rocks)) * CFrame.Angles(U.range(i, 3, -0.45, 0.45), a, U.range(i, 4, -0.45, 0.45)),
				v3(0.9, h, 1.1) * rocks, SOOT:Lerp(RED, hot * U.range(i, 5, 0.25, 0.85)), 0, hot < 0.05)
		end
		c:Glow(v3(0, 1, 0), 4 * hot * rocks, RED, hot * 0.7)
		c:Light(v3(0, 4, 4), hex("FF7A3A"), 34, 0.8 * sun + 2.4 * hot)

		-- dashed gold ripples on the ground
		local rip = U.window(t, 0.25, 0.6, 2.4, 2.9)
		for i = 1, 4 do
			for j = 0, 4 do
				local a = j * 1.2566 + i * 0.7 + t * (0.5 - i * 0.12)
				c:Ring(CFrame.new(0, 0.07, 0), 2.4 + i * 1.75, 0.09, GOLD, { from = a, to = a + 0.85, t0 = 1 - rip * (0.75 - i * 0.12), add = 0.7 })
			end
		end

		-- the eclipse
		if sun > 0.02 then
			local p = SUN - v3(0, 3.6 * (1 - U.ramp(t, 0.1, 0.6)), 0)
			c:Glow(p, 3.1 * sun, RED, 0.35 + 0.5 * U.ramp(t, 1.2, 1.7))
			c:Ball(p + v3(-0.24, 0.17, -0.25), 1.42 * sun, GOLD)
			c:Ball(p, 1.36 * sun, BLACK)
			c:Ring(CFrame.new(p) * CFrame.Angles(0.35, 0, -0.25), 2.25 * sun, 0.09, GOLD, { add = 0.8 })
			c:Sparkle(p + v3(0, -0.1, 1.5), 0.75 * sun * (1 + 0.2 * math.sin(t * 20)), CREAM)
			local thread = U.window(t, 0.3, 0.5, 0.9, 1.2)
			for i = -1, 1 do
				c:Line(p + v3(i * 0.3, -1, 0), v3(i * 0.4, 0.8, 0), 0.1, 0.1, GOLD, { t0 = 1 - 0.8 * thread, add = 1 })
			end
		end

		-- the dragon
		local head = U.lerp(0.02, 0.86, U.ramp(t, 0.55, 1.2)) + 0.28 * U.ramp(t, 1.62, 1.88)
		local tail = U.ramp(t, 1.55, 2.12) * 1.12
		if t > 0.55 and head - tail > 0.03 then
			local bite = U.ramp(t, 1.8, 1.92)
			local n = 14
			local function body(off, width, wob)
				local pts = {}
				for i = 0, n do
					local q = U.lerp(tail, head, i / n)
					local p = road(q)
					local d = (road(q + 0.01) - road(q - 0.01)).Unit
					pts[i + 1] = p + v3(-d.Y, d.X, 0) * (off + math.sin(q * 21 - t * 17) * wob)
				end
				return pts, function(k) return width * math.min(k * 2.4, 1) ^ 0.8 * (0.8 + 0.2 * k) end
			end
			local function layer(off, width, wob, color, c1, z)
				local pts, w = body(off, width, wob)
				c:Ribbon(pts, w, color, { c1 = c1, z = z })
			end
			-- licking flames down both sides
			for i = 1, c:Count(30) do
				local q = U.lerp(tail, head, i / 31)
				local d = (road(q + 0.01) - road(q - 0.01)).Unit
				local side = v3(-d.Y, d.X, 0) * (if i % 2 == 0 then 1 else -1)
				local k = math.min(i / 10, 1)
				flame(c, road(q) + side * 0.55 * k, (side * 0.75 - d).Unit, (1.7 + 0.8 * math.sin(t * 25 + i * 2)) * k, 0.9 * k,
					if i % 3 == 0 then ORANGE else EMBER, -0.2, math.sin(t * 18 + i))
			end
			layer(0, 2.5, 0.1, RUST, EMBER, 0)
			layer(0, 2.05, 0.14, EMBER, ORANGE, 0.3)
			layer(0.12, 1.35, 0.2, ORANGE, YELLOW, 0.6)
			layer(-0.2, 0.62, 0.32, YELLOW, YELLOW, 0.9)
			layer(0.35, 0.3, 0.4, CREAM, CREAM, 1.1)
			-- a spine of dark scales
			for i = 3, 22 do
				local q = U.lerp(tail, head, i / 23)
				local d = (road(q + 0.01) - road(q - 0.01)).Unit
				local up = v3(d.Y, -d.X, 0) * -1
				local p = road(q) + up * 0.75 + v3(0, 0, 0.3)
				flame(c, p, (up - d * 1.3).Unit, 0.95, 0.42, RUST, 1.2, 0)
			end
			c:Light(road((head + tail) / 2) + v3(0, 0, 4), ORANGE, 30, 2)
			if bite < 0.95 then
				local d = (road(head + 0.01) - road(head - 0.01)).Unit
				local p = road(head)
				c:With(CFrame.fromMatrix(p + v3(0, 0, 0.9), d, v3(-d.Y, d.X, 0).Unit, d:Cross(v3(-d.Y, d.X, 0).Unit)),
					1.12 * (1 - bite * 0.6) * U.ramp(t, 0.72, 0.95), function()
						dragonHead(c, t, 0.12 + 0.55 * U.window(t, 1.05, 1.35, 1.78, 1.9))
					end)
			end
		end

		-- the bite: a white cross, then the blast
		local flash = U.window(t, 1.72, 1.92, 1.98, 2.2)
		c:Sparkle(SUN + v3(0, -1.5, 3), 6 * flash, CREAM, { wide = 1.5, z = 3, fat = 0.2 })
		c:Glow(SUN - v3(0, 1.5, 0), 7 * flash, ORANGE, flash)
		if after > 0 then
			for i = 1, 40 do
				local h = i / 40
				local a = i * 2.4
				local skirt = i <= 14
				local grow = U.burst(after, 0, 0.42 + U.rnd(i, 9) * 0.15)
				local gone = U.ramp(after, 0.34 + U.rnd(i, 10) * 0.3, 0.8 + U.rnd(i, 10) * 0.45)
				local p, r
				if skirt then
					p = U.polar(i / 14 * 6.283, 5.6 * grow, 0.7)
					r = U.range(i, 11, 1.1, 1.9)
				else
					local e = (h - 0.35) / 0.65
					p = v3(math.cos(a) * 3.7 * math.sin(e * 2.6 + 0.4), 1.5 + e * 8, math.sin(a) * 3.2 * math.sin(e * 2.6 + 0.4)) * grow
					r = U.range(i, 11, 1.4, 2.5)
				end
				p += v3(math.cos(a), 1, 0) * after * 1.1
				r *= grow * (1 - gone)
				local heat = 1 - U.ramp(after, 0.05 + U.rnd(i, 12) * 0.12, 0.55)
				c:Puff(p, r, SOOT:Lerp(EMBER, heat), RUST:Lerp(ORANGE, math.max(heat, 0.3)), 0.92, if heat > 0.15 then ORANGE:Lerp(CREAM, heat) else nil)
				-- molten veins and the torn scraps they leave
				if i % 2 == 0 then
					local look = (c.cam - p).Unit
					local s = 1 - U.ramp(after, 0.8 + U.rnd(i, 13) * 0.3, 1.3 + U.rnd(i, 13) * 0.3)
					local pts = {}
					for j = 0, 4 do
						local q = a + j * 0.55 + after
						pts[j + 1] = p + look * (r + 0.1) + v3(math.cos(q), math.sin(q), 0) * (1.2 + after * 0.5)
					end
					c:Ribbon(pts, 0.75 * s * grow, YELLOW:Lerp(RUST, U.ramp(after, 0.25, 1)), { z = 0.8 })
				end
			end
			-- shockwave and sparks
			local wave = U.burst(after, 0, 0.55)
			local wf = 1 - U.ramp(after, 0.2, 0.6)
			c:Ring(CFrame.new(0, 0.4, 0), 9 * wave, 0.75 * wf, GOLD, { from = 2 + after, to = 6.9 + after, taper = true, add = 0.4 })
			c:Ring(CFrame.new(0, 7, 0) * CFrame.Angles(0.3, 0, -0.2), 6.5 * wave, 0.45 * wf, YELLOW, { from = after * 3, to = 4 + after * 3, taper = true, add = 0.4 })
			for i = 1, c:Count(54) do
				local life = U.range(i, 14, 0.35, 1.5)
				local k = after / life
				if k < 1 then
					local dir = v3(U.range(i, 15, -1, 1), U.range(i, 16, -0.15, 1.2), U.range(i, 17, -0.6, 0.6)).Unit
					local out = U.burst(k, 0, 1.2) * U.range(i, 18, 7, 13)
					local p = v3(0, 4.5, 0) + dir * out - v3(0, k * k * 3, 0)
					local long = i % 3 == 0 and after < 0.35
					c:Line(p, p + dir * (if long then 2.4 else 0.45), 0.24 * (1 - k), 0.24 * (1 - k) * (if long then 0 else 1),
						if i % 2 == 0 then YELLOW else ORANGE, { add = 0.7 })
				end
			end
			for i = 1, c:Count(16) do
				local k = after / U.range(i, 20, 0.7, 1.3)
				if k < 1 then
					local p = v3(0, 3, 0) + U.polar(i * 2.4, U.burst(k, 0, 1) * U.range(i, 21, 4, 9), k * (1 - k) * 18)
					c:Block(CFrame.new(p) * CFrame.Angles(k * 8, i, k * 5), Vector3.one * 0.7 * (1 - k * 0.8), SOOT, 0, true)
				end
			end
		end
	end,
}
