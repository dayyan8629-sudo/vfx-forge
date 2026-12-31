-- Classic cartoon explosion: flash, rolling fireball, dust ring, curling smoke.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local CREAM, YELLOW, ORANGE = hex("FFFBD0"), hex("FFD42E"), hex("FF8A12")
local LIT = { { 0.55, hex("FFC71F") }, { 0.85, hex("FF8E1C") }, { 1.15, hex("F2703A") }, { 1.5, hex("F09070") }, { 2, hex("D8785F") } }
local DARK = { { 0.55, hex("F07A0E") }, { 0.85, hex("DB3D12") }, { 1.15, hex("A92B30") }, { 1.5, hex("93384A") }, { 2, hex("9A4144") } }
local DUST, DUSTDARK = hex("F5A583"), hex("B4573F")

return {
	Duration = 3.6,
	Cues = { Hit = 0.5 },
	Hold = { { 0.54, 0.05 } },
	Draw = function(c, t)
		local BOOM = 0.5
		local a = t - BOOM
		if a > 0 then
			c:Shake(1.1 * (1 - U.ramp(a, 0.05, 0.5)))
			c:Zoom(4 * (1 - U.ramp(a, 0, 0.3)))
		end

		-- the fuse
		local fuse = U.window(t, 0.05, 0.4, 0.45, 0.52)
		c:Ball(v3(0, 1, 0), 0.45 * fuse, ORANGE)
		c:Ball(v3(0, 1, 0.2), 0.3 * fuse, YELLOW)
		c:Ring(CFrame.new(0, 0.1, 0), 2.4 - 1.4 * U.ramp(t, 0.1, 0.5), 0.12 * fuse, ORANGE)
		for i = 1, 6 do
			local d = U.polar(i * 1.05, 1)
			local r = 2.6 - 1.7 * U.ramp(t, 0.1, 0.5)
			c:Line(v3(0, 1, 0) + d * r, v3(0, 1, 0) + d * (r + 0.7 * fuse), 0.14 * fuse, 0, YELLOW)
		end

		if a <= 0 then
			return
		end
		-- flash: a spiky star inside a wide glow
		local flash = 1 - U.ramp(a, 0.05, 0.28)
		c:Glow(v3(0, 1.5, 0), 11 * flash, hex("FFD9A0"), flash)
		c:Light(v3(0, 5, 2), ORANGE, 40, 5 * (1 - U.ramp(a, 0.1, 0.9)))
		local spike = U.burst(a, 0, 0.12) * (1 - U.ramp(a, 0.45, 0.7))
		for i = 1, 11 do
			local ang = i / 11 * 6.283
			local d = v3(math.cos(ang), math.sin(ang) * 0.8 + 0.25, 0.3)
			local p = v3(0, 1.9, 3.4 * U.burst(a, 0.1, 0.4))
			c:Line(p, p + d * U.range(i, 1, 1.8, 3.1) * spike, 1.15 * spike, 0, CREAM, { z = 1.5 })
		end

		-- fireball puffs: hot in the middle, darkening from the outside
		for i = 1, 38 do
			local h = i / 38
			local ang = i * 2.39996
			local ring = math.sqrt(math.max(1 - (h * 2 - 1) ^ 2, 0))
			local side = math.cos(ang) * ring
			local grow = U.burst(a, 0, 0.5)
			local gone = U.ramp(a, 1.2 + h * 0.2 + U.rnd(i, 2) * 0.12, 1.6 + U.rnd(i, 3) * 0.35)
			local p = v3(side * 3.3, 3.1 + (h * 2 - 1) * 2.7, math.sin(ang) * ring * 2.8) * grow
			-- the middle opens up like a doughnut as it dies
			local open = U.ramp(a, 1.1, 1.8)
			p += v3(side * open * 1.8, a * 0.55, 0)
			local r = U.range(i, 4, 1.1, 2.2) * U.pop(a, 0, 0.35) * (1 - gone)
			local age = t + (U.rnd(i, 16) - 0.4) * 0.3
			local hot = 1 - U.ramp(age, 0.7, 1.35)
			local core = h < 0.6 and hot > 0.12
			c:Puff(p, r, U.grad(DARK, age), U.grad(LIT, age), 0.92, if core then U.grad(LIT, age):Lerp(CREAM, hot * 0.75) else nil)
		end
		c:Glow(v3(0, 3, 0), 6.5 * (1 - U.ramp(a, 0.2, 0.9)), ORANGE, 0.5 * (1 - U.ramp(a, 0.2, 0.9)))

		-- dust ring rolling along the ground
		for i = 1, 26 do
			local ang = i / 26 * 6.283
			local r = 5.7 * U.burst(a, 0.02, 0.6) + a * 0.45
			local gone = U.ramp(a, 0.7 + U.rnd(i, 5) * 0.35, 1.25 + U.rnd(i, 6) * 0.4)
			local s = U.range(i, 7, 0.65, 1.1) * U.pop(a, 0.05, 0.4) * (1 - gone)
			c:Puff(U.polar(ang, r, s * 0.6), s, DUSTDARK, DUST, 0.93)
		end
		local wave = 1 - U.ramp(a, 0.25, 0.8)
		c:Ring(CFrame.new(0, 0.12, 0), 7.2 * U.burst(a, 0, 0.45), 0.28 * wave, CREAM, { from = 0.4 + a, to = 3.6 + a, taper = true })
		c:Ring(CFrame.new(0, 0.12, 0), 7.6 * U.burst(a, 0, 0.5), 0.2 * wave, YELLOW, { from = 3.4 + a, to = 6.2 + a, taper = true })

		-- streaks and chunks
		for i = 1, 9 do
			local k = a / U.range(i, 8, 0.4, 0.7)
			if k < 1 then
				local d = v3(U.range(i, 9, -1, 1), U.range(i, 10, 0.35, 1), U.range(i, 11, -0.4, 0.7)).Unit
				local p = v3(0, 2.4, 0) + d * (3 + U.burst(k, 0, 1) * 5)
				c:Line(p, p - d * 2.3 * (1 - k), 0.5 * (1 - k), 0, YELLOW)
				c:Ball(p, 0.26 * (1 - k), YELLOW)
			end
		end
		for i = 1, c:Count(30) do
			local life = U.range(i, 12, 0.8, 1.9)
			local k = (a - 0.25) / life
			if k > 0 and k < 1 then
				local d = U.polar(i * 2.4, 3 + U.burst(k, 0, 1) * U.range(i, 13, 2, 5), 2 + U.range(i, 14, 0, 5) - k * k * 3)
				c:Egg(CFrame.new(d) * CFrame.Angles(i, k * 4, i), v3(0.62, 0.3, 0.36) * (1 - k), if i % 5 == 0 then ORANGE elseif i % 2 == 0 then DUST else DUSTDARK)
			end
		end

		-- two curls of smoke hang around at the sides
		for s = -1, 1, 2 do
			local gone = U.ramp(a, 2 + (1 - s) * 0.15, 2.75 + (1 - s) * 0.12)
			local born = U.ramp(a, 0.7, 1.2)
			local size = born * (1 - gone)
			if size > 0.02 then
				local drift = v3(s * (4.1 + a * 0.35), a * 0.2, 0.4)
				for i = 0, 7 do
					local k = i / 7
					local ang = 4 - k * 4.4
					local r = (1.15 - k * 0.72) * size
					local p = drift + v3(s * math.cos(ang) * 1.15, 2.7 + math.sin(ang) * 1.35, 0)
					c:Puff(p, r, U.grad(DARK, t), U.grad(LIT, t), 0.93)
				end
				c:Puff(drift + v3(s * 0.7, 0.7, 0.4), 1.15 * size, U.grad(DARK, t), U.grad(LIT, t), 0.93, nil, 0.8)
				c:Puff(drift + v3(-s * 0.7, 0.5, 0.5), 0.8 * size, U.grad(DARK, t), U.grad(LIT, t), 0.93, nil, 0.7)
			end
		end
	end,
}
