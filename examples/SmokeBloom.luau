-- A bloom of glowing cartoon smoke that cools from pink to grey violet and leaves one curling wisp.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local WHITE, HOTPINK, ROSE = hex("FFF0FF"), hex("FF2C9E"), hex("FF6FD0")
local LIGHT = { { 0.15, hex("FFA8F2") }, { 0.8, hex("EFA9F5") }, { 1.4, hex("C39ADF") }, { 1.9, hex("8E70B0") } }
local SHADE = { { 0.15, hex("F04FC4") }, { 0.8, hex("A868C4") }, { 1.4, hex("6B4C91") }, { 1.9, hex("4A3868") } }

return {
	Duration = 3.1,
	Cues = { Hit = 0.1 },
	Draw = function(c, t)
		c:Shake(0.6 * U.ramp(t, 0.05, 0.1) * (1 - U.ramp(t, 0.15, 0.5)))
		local ring = U.burst(t, 0.12, 0.5)
		local ringFade = 1 - U.ramp(t, 2.2, 2.9)
		local heat = 1 - U.ramp(t, 0.3, 1.5)
		local light, shade = U.grad(LIGHT, t), U.grad(SHADE, t)

		-- opening flash
		local flash = U.window(t, 0, 0.12, 0.16, 0.42)
		c:Glow(v3(0, 1.5, 0), 6 * flash, ROSE, flash)
		c:Line(v3(0, 0, 1), v3(0.6, 12 * flash, 0), 0.5 * flash, 0, WHITE, { add = 1 })
		c:Light(v3(0, 4, 5), HOTPINK, 26, 3 * heat * U.ramp(t, 0, 0.15) + 0.4 * ringFade)

		-- ground ring with thorns
		if ringFade > 0.02 then
			c:Ring(CFrame.new(0, 0.1, 0), 7.6 * ring, 0.26 * ringFade, ROSE, { add = 0.6 })
			c:Ring(CFrame.new(0, 0.08, 0), 7 * ring, 0.12 * ringFade, HOTPINK, { add = 0.6 })
			for i = 1, 11 do
				local a = i / 11 * math.pi * 2 + 0.25
				local p = U.polar(a, 7.6 * ring, 0.12)
				local side = U.polar(a + math.pi / 2, 0.8 * ringFade)
				c:Line(p, p + U.polar(a, 1.3 * ringFade, 0.1), 0.4 * ringFade, 0, HOTPINK, { add = 0.4 })
				c:Line(p, p + side, 0.36 * ringFade, 0, ROSE, { add = 0.4 })
				c:Line(p, p - side, 0.36 * ringFade, 0, ROSE, { add = 0.4 })
			end
		end

		-- the cloud: an uneven dome of puffs that keeps rolling upwards
		for i = 1, 46 do
			local h = (i / 46) ^ 0.85
			local a = i * 2.39996
			local spread = 4.4 * math.sqrt(math.max(1 - h * h * 0.93, 0)) * U.range(i, 1, 0.78, 1.08)
			local grow = U.burst(t, 0.1 + h * 0.12, 0.62 + h * 0.3)
			local gone = U.ramp(t, 1.45 + U.rnd(i, 2) * 0.28, 1.85 + U.rnd(i, 3) * 0.15)
			local r = U.range(i, 4, 1.15, 2.1) * (1 - h * 0.2) * U.pop(t, 0.08 + h * 0.08, 0.45) * (1 - gone)
			local p = v3(math.cos(a) * spread + h * 0.8, 0.7 + h * 6 + (t - 0.6) * 0.35, math.sin(a) * spread * 0.85) * v3(grow, grow, grow)
			p += v3(gone * 1.5, gone * 1.2, 0)
			local core = heat > 0.1 and h < 0.55 and i % 2 == 0
			c:Puff(p, r, shade, light, 0.92 - gone * 0.2, if core then light:Lerp(HOTPINK:Lerp(WHITE, 0.45), heat) else nil)
			-- brush strokes over the puffs
			if i % 3 == 0 and r > 0.4 and h > 0.3 then
				local look = (c.cam - p).Unit
				local side = look:Cross(Vector3.yAxis).Unit
				local pts = {}
				for j = 0, 4 do
					local q = -0.7 + j * 0.5
					pts[j + 1] = p + look * r * 0.9 + (side * -math.cos(q) + v3(0, math.sin(q), 0)) * r * 1.05
				end
				c:Ribbon(pts, r * 0.34, light:Lerp(WHITE, 0.4), { z = 0.8 })
			end
		end
		-- skirt that stays on the floor longest
		for i = 1, 22 do
			local a = i / 22 * math.pi * 2
			local gone = U.ramp(t, 1.75 + U.rnd(i, 5) * 0.6, 2.3 + U.rnd(i, 6) * 0.6)
			local r = U.range(i, 7, 0.85, 1.35) * U.pop(t, 0.12, 0.5) * (1 - gone)
			c:Puff(U.polar(a, (5 + U.rnd(i, 8) * 0.9) * ring + t * 0.2, r * 0.3), r, shade, light, 0.92, nil, 0.62)
		end

		-- the last wisp: a thick S that thins out at the top
		local wisp = U.window(t, 1.55, 1.9, 2.4, 2.85)
		if wisp > 0.02 then
			local rise = (t - 1.6) * 0.8
			local pts = {
				v3(-0.6, 0.3, 0.5), v3(0.6, 1.8, 0.5), v3(-0.3, 3.2 + rise * 0.3, 0.5), v3(-1.7, 4.3 + rise * 0.5, 0.5),
				v3(-0.8, 5.9 + rise * 0.7, 0.5), v3(1.6, 6.6 + rise, 0.5), v3(3.7, 7.1 + rise, 0.5), v3(4.1, 8.1 + rise, 0.5), v3(2.6, 8.5 + rise, 0.5),
			}
			c:Ribbon(pts, function(k) return (0.5 + 1.9 * math.sin(math.pi * math.min(k * 1.5, 1))) * (1 - k) ^ 0.45 * wisp end, shade)
			for i, p in pts do
				pts[i] = p + v3(-0.16, 0.16, 0)
			end
			c:Ribbon(pts, function(k) return (0.2 + 1.1 * math.sin(math.pi * math.min(k * 1.5, 1))) * (1 - k) ^ 0.6 * wisp end, light, { z = 0.5 })
		end

		-- slashes that whip around the cloud
		for i, s in { { 0.2, 7.2, 0.45, HOTPINK }, { 0.32, 6.4, 0.42, WHITE }, { 0.5, 7, 0.3, light } } do
			local k = (t - s[1]) / 0.95
			if k > 0 and k < 1 then
				local a = -1 - i * 2.3 - U.burst(k, 0, 1) * 2.6
				c:Ring(CFrame.new(0, 4.6, 0) * CFrame.Angles(0.35 * i - 0.6, 0, 0.5 - i * 0.25), s[2], s[3] * (1 - k), s[4],
					{ from = a, to = a + 1.7, taper = true, z = 1 })
			end
		end
		-- diamonds
		for i = 1, c:Count(26) do
			local k = (t - 0.2 - U.rnd(i, 10) * 0.5) / U.range(i, 11, 0.8, 1.6)
			if k > 0 and k < 1 then
				local p = U.polar(i * 2.4, 2 + U.burst(k, 0, 1) * U.range(i, 12, 4, 7), 1 + U.burst(k, 0, 1) * U.range(i, 13, 2, 9))
				c:Block(CFrame.new(p) * CFrame.Angles(k * 5, i, 0.8), v3(0.3, 0.42, 0.1) * (1 - k), if i % 2 == 0 then HOTPINK else ROSE)
			end
		end
	end,
}
