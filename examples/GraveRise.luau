-- The ground cracks open and a giant skeleton claws its way out with two smaller ones.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local BONE, BONE_DARK = hex("8FE8B0"), hex("3FA878")
local LIME, HOT = hex("8DFF2E"), hex("EBFFB0")
local TEAL, DEEP, MINT = hex("0B7A66"), hex("06403F"), hex("4DFFB4")
local ROCK, BLACK = hex("1A2623"), hex("04120C")

local function skull(c, open, turn)
	c:With(CFrame.Angles(0.12, turn, 0), 1, function()
		c:Egg(CFrame.new(0, 0.35, -0.1), v3(2.1, 2, 2.3), BONE, 0, true)
		c:Block(CFrame.new(0, -0.5, 0.45), v3(1.25, 0.75, 1), BONE, 0, true)
		for s = -1, 1, 2 do
			c:Egg(CFrame.new(s * 0.45, 0.12, 0.88), v3(0.62, 0.6, 0.45), BLACK)
			c:Ball(v3(s * 0.43, 0.12, 1.1), 0.1, HOT)
			c:Egg(CFrame.new(s * 0.72, -0.25, 0.6), v3(0.5, 0.4, 0.7), BONE, 0, true)
			c:Line(v3(s * 0.8, 0.62, 1.12), v3(s * 0.14, 0.34, 1.16), 0.2, 0.1, BONE_DARK, { z = 0.1 })
		end
		c:Tri(v3(0, -0.02, 1.08), v3(-0.13, -0.3, 1.08), v3(0.13, -0.3, 1.08), 0.06, BLACK)
		for i = -2, 2 do
			c:Block(CFrame.new(i * 0.23, -0.95, 0.9), v3(0.17, 0.24, 0.14), HOT, 0, true)
		end
		c:With(CFrame.new(0, -0.95, 0) * CFrame.Angles(open, 0, 0), 1, function()
			c:Block(CFrame.new(0, -0.42, 0.5), v3(1.1, 0.3, 0.95), BONE, 0, true)
			for i = -2, 2 do
				c:Block(CFrame.new(i * 0.2, -0.18, 0.9), v3(0.15, 0.2, 0.12), HOT, 0, true)
			end
		end)
	end)
end

local function bone(c, a, b, r)
	c:Rod(a, b, r, BONE, 0, true)
	c:Ball(a, r * 1.45, BONE, 0, true)
	c:Ball(b, r * 1.45, BONE, 0, true)
end

-- fingers fan out around "up" and curl towards the front
local function hand(c, cf, size, curl)
	c:With(cf, size, function()
		c:Egg(CFrame.new(0, 0.4, 0), v3(1.15, 1, 0.45), BONE_DARK, 0, true)
		for i = 0, 4 do
			local fan = (i - 2) * 0.27
			local p = v3((i - 2) * 0.25, 0.7, 0)
			local bend = 0
			local len = if i == 0 then 0.6 else 0.85
			for j = 1, 3 do
				local d = v3(math.sin(fan) * math.cos(bend), math.cos(fan) * math.cos(bend), math.sin(bend))
				local q = p + d * len
				bone(c, p, q, 0.13 - j * 0.02)
				p = q
				bend += curl
				len *= 0.82
			end
		end
	end)
end

local function torso(c, steps)
	for i = 0, 8 do
		c:Block(CFrame.new(0, i * 0.62 - 1, -0.25), v3(0.42, 0.42, 0.5), BONE_DARK, 0, true)
	end
	c:Block(CFrame.new(0, 2.9, 0.75), v3(0.34, 1.9, 0.18), BONE, 0, true)
	for i = 0, 5 do
		local y, w = 3.8 - i * 0.6, 1.5 - math.abs(i - 1.5) * 0.17
		for s = -1, 1, 2 do
			local prev
			for k = 0, 5, 5 / steps do
				local a = k / 5 * math.pi * 0.93
				local p = v3(s * math.sin(a) * w, y - k * 0.075, -0.25 - math.cos(a) * 0.55 + k * 0.1)
				if prev then
					c:Rod(prev, p, 0.12, BONE, 0, true)
				end
				prev = p
			end
		end
	end
	for s = -1, 1, 2 do
		bone(c, v3(0, 4.1, 0.5), v3(s * 1.9, 4.2, 0), 0.14)
	end
end

local function ghost(c, i, t)
	local k = (t - 1 - i * 0.09) / 1.9
	if k <= 0 or k >= 1 then
		return
	end
	local a0 = i * 1.35
	local function at(q)
		local a = a0 + q * 4.2
		return v3(math.cos(a) * (2.5 + q * 7), 1 + q * 9 + math.sin(q * 9 + i) * 0.8, math.sin(a) * 3 + 1)
	end
	local fade = U.window(k, 0, 0.15, 0.8, 1)
	local pts = {}
	for j = 0, 5 do
		pts[j + 1] = at(math.max(k - j * 0.028, 0)) + v3(0, math.sin(t * 14 - j) * 0.09 * j, 0)
	end
	c:Ribbon(pts, function(q) return (1 - q) * 0.95 * fade end, MINT, { c1 = TEAL, t0 = 0.05, t1 = 0.6 })
	local p = pts[1]
	c:Ball(p, 0.52 * fade, hex("B8FFE0"))
	local look = (c.cam - p).Unit
	local right = Vector3.yAxis:Cross(look).Unit
	for s = -1, 1, 2 do
		c:Ball(p + look * 0.46 * fade + right * s * 0.18, 0.11 * fade, BLACK)
	end
	c:Ball(p + look * 0.45 * fade - v3(0, 0.22, 0), 0.1 * fade, BLACK)
end

return {
	Duration = 3.6,
	Cues = { Start = 0.12 },
	Draw = function(c, t)
		c:Shake(0.35 * U.window(t, 0.1, 0.25, 0.9, 1.5))
		local open = U.pop(t, 0.12, 0.5) * (1 - U.ramp(t, 2.95, 3.4))
		local power = U.window(t, 0.1, 0.45, 2.7, 3.35)
		local flick = 1 + 0.08 * math.sin(t * 41) + 0.06 * math.sin(t * 67)

		-- glowing cracks
		for i = 1, 16 do
			local a = i / 16 * math.pi * 2 + U.rnd(i, 1) * 0.3
			local len = U.range(i, 2, 5, 10.5) * open
			local p = U.polar(a, 1.5 * open, 0.08)
			for j = 1, 4 do
				a += (U.rnd(i * 7 + j, 3) - 0.5) * 0.75
				local q = p + U.polar(a, len / 4)
				c:Line(p, q, 0.42 * (5 - j) / 4 * power, 0.42 * (4 - j) / 4 * power, LIME, { add = 0.5 })
				if j == 2 then
					c:Line(q, q + U.polar(a + 0.9, len / 5), 0.18 * power, 0, LIME, { add = 0.5 })
				end
				p = q
			end
		end
		-- broken rock around the hole
		for i = 1, c:Count(34) do
			local a = i * 2.4
			local r = U.range(i, 4, 2.3, 5) * open
			local s = U.range(i, 5, 0.5, 1.25) * open
			c:Block(CFrame.new(U.polar(a, r, 0.2 * open)) * CFrame.Angles(U.rnd(i, 6) * 0.9, a, U.rnd(i, 7) * 0.9),
				v3(s * 1.4, s * 0.6, s), ROCK, 0, true)
		end
		-- light
		c:Disc(v3(0, 0.1, 0), 2.5 * open, HOT)
		c:Glow(v3(0, 0.6, 0), 4.2 * power * flick, LIME, power)
		c:Light(v3(0, 2.5, 5), LIME, 22, 1.1 * power * flick)
		c:Light(v3(0, 1, 0), LIME, 18, 1.5 * power)
		for i = 1, 7 do
			local x = (i - 4) * 0.7
			c:Line(v3(x, 0, -3), v3(x * 1.1, 9 + U.rnd(i, 9) * 7, -3), U.range(i, 8, 0.15, 0.6) * power, 0.3 * power, LIME,
				{ t0 = 0.55, t1 = 1, add = 1 })
		end
		-- fire tongues
		for i = 1, c:Count(20) do
			local cyc = (t * 1.9 + U.rnd(i, 10)) % 1
			local a = i * 2.4
			local h = U.range(i, 11, 2.2, 4.6) * power * math.sin(math.pi * cyc)
			local b = U.polar(a, 1.4, 0)
			c:Ribbon({ b, b * 1.25 + v3(0, h * 0.5, 0), b * 1.9 + v3(math.sin(t * 9 + i) * 0.4, h, 0) },
				function(k) return (1 - k) * 0.95 * power end, HOT, { c1 = LIME, t0 = 0.1, t1 = 0.5, add = 0.4 })
		end
		-- shadow tentacles with a bright edge
		for i = 1, 9 do
			local grow = U.ramp(t, 0.3 + U.rnd(i, 12) * 0.35, 0.95) * (1 - U.ramp(t, 2.8 + U.rnd(i, 13) * 0.2, 3.4))
			if grow > 0.02 then
				local a = i / 9 * math.pi * 2 + 0.3
				local side = math.cos(a)
				local tall = U.range(i, 14, 6, 11) * (if math.sin(a) > 0.25 then 0.4 else 1) -- short in front, so the skeleton stays visible
				local pts, edge = {}, {}
				for j = 0, 7 do
					local k = j / 7 * grow
					local curl = math.sin(k * 5 + t * 2.4 + i) * k * 1.5
					local p = v3(side * (1.2 + math.sin(k * 2.6) * 5.5) + curl, k * tall, math.sin(a) * (1.2 + k * 2.5))
					pts[j + 1] = p
					edge[j + 1] = p + v3(side * -0.16, 0, 0.1)
				end
				c:Ribbon(pts, function(k) return 1.25 * (1 - k) ^ 0.7 * grow end, TEAL, { c1 = DEEP })
				c:Ribbon(edge, function(k) return 0.24 * (1 - k) * grow end, LIME, { c1 = MINT, z = 0.3 })
			end
		end
		-- dark swirl behind everything
		local swirl = U.window(t, 1.1, 1.6, 2, 2.6)
		for i = 0, 2 do
			c:Ring(CFrame.new(0, 5.5, -4) * CFrame.Angles(math.pi / 2 - 0.25, 0, 0), 6.4 + i * 0.6, (1.5 - i * 0.4) * swirl,
				if i == 2 then TEAL else DEEP, { from = t * 2 + i, to = t * 2 + i + 3.9 * swirl, taper = true, t0 = 0.15 })
		end

		-- the big skeleton, raised arm first
		local arm = U.pop(t, 0.42, 0.72) * (1 - U.ramp(t, 2, 2.3))
		local body = U.pop(t, 0.8, 1.12) * (1 - U.ramp(t, 1.98, 2.3))
		local sway = math.sin(t * 5) * 0.12
		if body > 0.01 then
			c:With(CFrame.new(0.9, -9 * (1 - body) + 0.3, -0.3) * CFrame.Angles(0.08, -0.2, sway * 0.5), 1.35, function()
				torso(c, 5)
				local roar = U.window(t, 1.05, 1.2, 1.7, 1.95)
				c:With(CFrame.new(0, 5.6, 0.45), 1.05, function()
					skull(c, 0.15 + roar * 0.55, -0.25 + U.ramp(t, 1.6, 2) * 0.45)
				end)
				bone(c, v3(1.9, 4.2, 0), v3(2.9, 2, 0.5), 0.22)
				bone(c, v3(2.9, 2, 0.5), v3(2.1, -0.5, 1.4), 0.18)
			end)
		end
		if arm > 0.01 then
			local base = v3(0, -10 * (1 - arm), 0)
			local elbow = base + v3(-2.6, 1.6, 1)
			local wrist = base + v3(-4.2 + sway * 2, 6.3, 1.3)
			bone(c, elbow, wrist, 0.26)
			bone(c, elbow + v3(0.5, 0.2, 0), wrist + v3(0.42, 0, 0), 0.2)
			bone(c, elbow, base + v3(-1.5, 5.2 * body, -0.2), 0.26 * body)
			hand(c, CFrame.new(wrist) * CFrame.Angles(0.1, 0.2, 0.05), 1.65, 0.45 + U.window(t, 1.1, 1.4, 1.7, 2) * 0.35)
		end
		-- two smaller ones crawling out at the sides
		for s = -1, 1, 2 do
			local up = U.pop(t, 1 + (s + 1) * 0.06, 1.3) * (1 - U.ramp(t, 2.1 + (s + 1) * 0.08, 2.4))
			if up > 0.01 then
				c:Disc(v3(s * 8, 0.07, 0.4), 1.9 * up, hex("3E9A1A"))
				c:Light(v3(s * 8, 1.5, 4), LIME, 9, 0.35 * up)
				c:With(CFrame.new(s * 8, -4 * (1 - up) - 1.3, 1) * CFrame.Angles(0.35, -s * 0.25, 0), 0.62, function()
					torso(c, 3)
					c:With(CFrame.new(0, 5.5, 0.7), 1.1, function()
						skull(c, 0.2 + 0.2 * math.sin(t * 12), 0)
					end)
					for q = -1, 1, 2 do
						bone(c, v3(q * 1.9, 4.2, 0), v3(q * 3.1, 4.4, 1), 0.2)
						bone(c, v3(q * 3.1, 4.4, 1), v3(q * 3, 1.6, 2.6), 0.18)
						hand(c, CFrame.new(q * 3, 1.8, 2.6) * CFrame.Angles(1.9, 0, 0), 0.7, 0.3)
					end
				end)
			end
		end
		for i = 1, 6 do
			ghost(c, i, t)
		end
		-- flying chips
		for i = 1, c:Count(22) do
			local k = (t - 0.4 - U.rnd(i, 20) * 0.3) / 0.9
			if k > 0 and k < 1 then
				local p = U.polar(i * 2.4, 1 + k * U.range(i, 21, 4, 9), 0.3 + k * (1 - k) * U.range(i, 22, 10, 26))
				c:Block(CFrame.new(p) * CFrame.Angles(k * 9, i, k * 7), Vector3.one * 0.34 * (1 - k), if i % 3 == 0 then LIME else ROCK)
			end
		end
	end,
}
