-- A star charges, a crystal ring snaps open and fires a pink beam along +X.
-- Option: Length (studs, default 46).
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local WHITE, PALE = hex("FFF4FC"), hex("FF9BE3")
local PINK, MAGENTA = hex("FF2FA8"), hex("C4127F")
local VIOLET, DARK = hex("7A35C9"), hex("35205F")

return {
	Duration = 3.1,
	Cues = { Charge = 0.05, Fire = 0.85, End = 2.05 },
	Draw = function(c, t, o)
		local length = o.Length or 46
		local src = v3(0, 4, 0)
		local charge = U.window(t, 0.05, 0.6, 2.2, 2.6)
		local fire = U.window(t, 0.82, 0.95, 2.05, 2.25)
		c:Shake(0.3 * fire + 0.5 * U.window(t, 0.82, 0.86, 0.9, 1.1))
		c:Zoom(5 * U.window(t, 0.82, 0.88, 0.95, 1.4) - 3 * U.window(t, 0.3, 0.75, 0.78, 0.84))
		local shake = math.sin(t * 90) * 0.05

		-- ground seal
		local seal = U.window(t, 0.05, 0.35, 2.4, 2.9)
		c:Ring(CFrame.new(0, 0.08, 0), 2.6 * seal, 0.24 * seal, PALE, { add = 0.6 })
		c:Ring(CFrame.new(0, 0.08, 0), 3.05 * seal, 0.12 * seal, PINK, { add = 0.6 })
		for i = 0, 3 do
			local a = i * math.pi / 2 + t
			c:Line(U.polar(a, 2.4 * seal, 0.1), U.polar(a, 4.6 * seal, 0.1), 0.35 * seal, 0, PINK, { add = 0.6 })
		end
		c:Glow(v3(0, 0.2, 0), 3 * seal, PINK, seal * 0.6)
		c:Light(src + v3(0, 0, 3), PINK, 22, 1.5 * charge + 2 * fire)

		-- star and tilted orbit
		local beat = 1 + 0.12 * math.sin(t * 34)
		c:Sparkle(src + v3(0, 0, 0.6), (1.1 + 1.5 * U.ramp(t, 0.3, 0.8) + fire) * charge * beat, WHITE, { wide = 1.5, z = 2.5 })
		c:Glow(src, 1.8 * charge, PALE, charge)
		local orbit = U.window(t, 0.05, 0.35, 0.7, 0.85) + U.window(t, 2.2, 2.35, 2.5, 2.75)
		c:Ring(CFrame.new(src) * CFrame.Angles(0.18, 0, 0.14), 3 * orbit, 0.13 * orbit, WHITE, { add = 1 })

		-- shadow plume that curls up and back from the source
		local plume = U.window(t, 0.25, 0.75, 2.05, 2.4)
		if plume > 0.02 then
			for i = 0, 2 do
				local pts = {}
				for j = 0, 7 do
					local k = j / 7 * plume
					local a = -0.1 + k * 3
					pts[j + 1] = src + v3(-2.9 + math.cos(a) * (3 + i * 0.35), math.sin(a) * (3.4 - i * 0.5) + math.sin(t * 6 + j) * 0.1, -0.4 - i * 0.2)
				end
				c:Ribbon(pts, function(k) return (1.9 - i * 0.55) * math.sin(math.pi * (0.12 + k * 0.88)) * plume end,
					({ DARK, VIOLET, MAGENTA })[i + 1], { c1 = DARK, z = i * 1.2 })
			end
		end

		-- crystal ring, facing along the beam
		local ring = U.pop(t, 0.66, 0.88) * (1 - U.ramp(t, 2.1, 2.35))
		if ring > 0.02 then
			local face = CFrame.new(src + v3(0.3 + shake, 0, 0)) * CFrame.Angles(0, 0.75, math.pi / 2)
			c:Ring(face, 2.7 * ring, 0.85, PINK)
			c:Ring(face, 2.5 * ring, 0.32, PALE, { z = 0.4 })
			c:Ring(face * CFrame.new(0, -0.5, 0), 3.1 * ring, 0.16, WHITE, { z = 0.5, add = 1 })
			for i = 1, 14 do
				local a = i / 14 * math.pi * 2 + t * 1.6
				local r = 2.6 * ring
				local tip = r + U.range(i, 1, 0.5, 1.3)
				c:Tri(face * U.polar(a - 0.2, r), face * U.polar(a + 0.2, r), face * (U.polar(a + 0.12, tip) + v3(0, -0.5, 0)), 0.14,
					if i % 3 == 0 then PALE elseif i % 3 == 1 then PINK else MAGENTA)
			end
		end

		-- the beam: grows out fast, then its tail leaves the source
		local head = length * U.ramp(t, 0.8, 0.98)
		local tail = length * U.ramp(t, 2.02, 2.3)
		if fire > 0 and head - tail > 0.3 then
			local a, b = src + v3(tail, 0, 0), src + v3(head, 0, 0)
			local w = 1 + 0.07 * math.sin(t * 55)
			c:Rod(a, b, 0.72 * w, WHITE)
			c:Rod(a, b, 1.02 * w, PALE, 0.72)
			c:Rod(a, b, 1.3 * w, PINK, 0.6)
			c:Rod(a, b, 1.9 * w, PINK, 0.86)
			c:Line(a, a - v3(math.min(tail, 5), 0, 0), 1.6, 0, WHITE, { add = 1 })
			c:Line(v3(tail, 0.1, 0), v3(head, 0.1, 0), 3, 3, PINK, { t0 = 0.9, add = 1 })
			for i = 1, c:Count(16) do
				local x = (U.rnd(i, 2) * length + t * U.range(i, 3, 60, 95)) % length
				if x > tail and x < head then
					local ang = U.rnd(i, 4) * 6.28
					local p = src + v3(x, math.sin(ang) * 1.15, math.abs(math.cos(ang)) * 1.15)
					c:Line(p, p + v3(U.range(i, 5, 2, 5), 0, 0), 0.24, 0, if i % 2 == 0 then WHITE else MAGENTA, { z = 1 })
				end
			end
			for i = 0, 3 do
				c:Light(v3(5 + i * length / 4, 3, 3), PINK, 16, 1.6 * fire)
			end
			-- shadow claws wrapping round the beam
			for i = 0, 2 do
				local cyc = (t * 1.7 + i / 3) % 1
				local x0 = cyc * length * 0.95
				if x0 > tail and x0 < head then
					local show = math.sin(math.pi * cyc)
					for q = 0, 2 do
						local pts = {}
						for j = 0, 8 do
							local k = j / 8
							local ang = k * 4.3 + i * 2 + q * 1.9 + t * 7
							local r = 1.45 + (1 - k) * 0.5 + q * 0.2
							pts[j + 1] = src + v3(x0 - (1 - k) * (8 - q), math.sin(ang) * r, math.cos(ang) * r)
						end
						c:Ribbon(pts, function(k) return (1.15 - q * 0.3) * k ^ 0.6 * (1.15 - k) * 2.2 * show end,
							if q == 1 then PINK else DARK, { c1 = if q == 0 then VIOLET else MAGENTA, z = if q == 1 then 0.5 else 0 })
					end
				end
			end
		end

		-- low smoke dragged along the floor
		for i = 1, 38 do
			local born = 0.86 + U.rnd(i, 7) * 0.25
			local size = U.pop(t, born, born + 0.35) * (1 - U.ramp(t, 2.1 + U.rnd(i, 8) * 0.5, 2.6 + U.rnd(i, 8) * 0.45))
			if size > 0.03 then
				local x = 1.5 + (i / 38) * (length - 4) + (t - born) * 2.2
				local z = (if i % 2 == 0 then 1 else -1) * U.range(i, 9, 0.6, 3)
				local s = U.range(i, 10, 0.5, 1.6) * size
				local cf = CFrame.new(x, 0.25 * s, z) * CFrame.Angles(0, U.range(i, 11, -0.4, 0.4), U.range(i, 12, -0.15, 0.4))
				c:Egg(cf, v3(4.2, 1.1, 1.8) * s, DARK)
				c:Egg(cf * CFrame.new(-0.3 * s, 0.24 * s, 0.25 * s), v3(3.3, 0.8, 1.5) * s, VIOLET:Lerp(DARK, U.ramp(t, 2, 2.6) * 0.7))
				if fire > 0.1 then
					c:Egg(cf * CFrame.new(-0.4 * s, 0.42 * s, 0.1), v3(2, 0.55, 1) * s * fire, MAGENTA)
				end
			end
		end
		-- drifting slivers
		for i = 1, c:Count(16) do
			local k = (t - 0.9 - U.rnd(i, 13) * 1.2) / 0.9
			if k > 0 and k < 1 then
				local p = v3(U.rnd(i, 14) * length * 0.8 + k * 5, 4 + U.range(i, 15, -2, 3.5), 1)
				c:Line(p, p + v3(1.4, 0.25, 0), 0.2 * (1 - k), 0, if i % 2 == 0 then WHITE else PINK, { add = 0.5 })
			end
		end
	end,
}
