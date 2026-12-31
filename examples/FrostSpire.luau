-- Ice races forward along the ground (-Z) and bursts up as one giant crystal, which then shatters.
-- Option: Reach (studs to the big crystal, default 19).
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local ICE = { hex("1D4FA8"), hex("4FA6F0"), hex("A6E6FF"), hex("F4FEFF") }
local DEEP, MIST, FOG = hex("16306E"), hex("9CCBEE"), hex("4C7FC0")
local HIT, BREAK = 0.72, 1.72

return {
	Duration = 2.6,
	Cues = { Cast = 0.12, Hit = HIT, Shatter = BREAK },
	Hold = { { HIT + 0.04, 0.07 } },
	Preview = { Eye = v3(27, 11, 3), Look = v3(0, 5, -11), Dummy = { v3(0, 0, 0), v3(0, 0, -19) } },
	Draw = function(c, t, o)
		local reach = o.Reach or 19
		local a, b = t - HIT, t - BREAK
		local goal = v3(0, 0, -reach)

		-- cast: cold gathers at the hands
		local cast = U.window(t, 0, 0.1, 0.14, 0.3)
		c:Sparkle(v3(0, 3, -1.8), 2.2 * cast, ICE[4])
		c:Ring(CFrame.new(0, 0.1, 0), 3.4 - 2 * U.ramp(t, 0, 0.2), 0.25 * cast, ICE[3], { add = 0.5 })

		-- the row of spikes: each one bursts up as the front passes it
		local rows = 11
		for i = 1, rows do
			local k = i / (rows + 1)
			local born = 0.14 + k * (HIT - 0.2)
			local melt = U.ramp(t, 1.05 + k * 0.35, 1.3 + k * 0.4)
			local up = U.pop(t, born, born + 0.13) * (1 - melt)
			if up > 0.02 then
				local side = if i % 2 == 0 then 1 else -1
				local p = v3(side * U.range(i, 1, 0.3, 1.1), -0.2, -1.5 - k * (reach - 2))
				local h = U.lerp(1.8, 4.6, k) * U.range(i, 2, 0.8, 1.2) * up
				c:Crystal(p, p + v3(side * h * 0.3, h, -h * 0.35), 0.3 * h * 0.8, ICE, { sides = 4, spin = i })
				c:Crystal(p + v3(-side * 0.9, 0, 0.4), p + v3(-side * (0.9 + h * 0.3), h * 0.5, 0), 0.16 * h, ICE, { sides = 4, spin = i * 2 })
			end
		end
		-- a crest of frost at the front of the run
		if t > 0.14 and t < HIT then
			local z = -1.5 - (t - 0.14) / (HIT - 0.2) * (reach - 2)
			for i = 1, 5 do
				local s = (i - 3) * 0.6
				c:Flame(v3(s, 0, z + math.abs(s) * 0.8), v3(s * 0.3, 0.8, 0.5).Unit, 2.4, 0.8, { ICE[2], ICE[2], ICE[3], ICE[4] }, t * 20 + i)
			end
			c:Light(v3(2, 3, z), ICE[3], 16, 2)
			c:Shake(0.15)
		end
		-- frozen floor with a jagged edge
		local floor = U.burst(a, 0, 0.3) * (1 - U.ramp(b, 0.25, 0.8))
		if floor > 0.02 then
			c:Disc(goal + v3(0, 0.03, 0), 6.2 * floor, DEEP)
			for i = 1, 13 do
				local ang = i / 13 * 6.283
				local w = U.polar(ang + 1.571, 1.5 * floor)
				local e = goal + U.polar(ang, 5.6 * floor, 0.06)
				c:Tri(e - w, e + w, e + U.polar(ang, U.range(i, 3, 1.6, 4) * floor), 0.05, if i % 3 == 0 then ICE[2] else DEEP)
			end
			c:Cracks(goal, 9, 7.5, 0.5, U.burst(a, 0, 0.15), floor * 0.9, ICE, 4)
		end

		if a > 0 then
			-- the giant crystal and its court
			if b < 0 then
				local up = U.pop(a, 0, 0.16)
				local shiver = U.ramp(b, -0.28, 0) * 0.12
				local wob = v3(math.sin(t * 95), 0, math.cos(t * 83)) * shiver
				c:Crystal(goal + v3(0, -0.5, 0), goal + v3(0.6, 14 * up, -1) + wob, 2.3 * up, ICE, { sides = 6, spin = 0.4, waist = 0.6 })
				for i = 1, 9 do
					local ang = i / 9 * 6.283 + 0.3
					local rise = U.pop(a, 0.02 + U.rnd(i, 4) * 0.07, 0.2 + U.rnd(i, 4) * 0.08)
					local h = U.range(i, 5, 4, 8.5) * rise
					local p = goal + U.polar(ang, 1.9, -0.4)
					c:Crystal(p, p + U.polar(ang, h * 0.62, h) + wob, U.range(i, 6, 0.6, 1.1) * rise, ICE, { sides = 4, spin = i })
				end
				-- a light that slides over the ice while it stands
				local glint = U.window(a, 0.35, 0.5, 0.55, 0.75)
				c:Sparkle(goal + v3(1, 5 + a * 7, 3), 2.4 * glint, ICE[4], { z = 3 })
			end
			-- hit
			local flash = 1 - U.ramp(a, 0.04, 0.24)
			c:Glow(goal + v3(0, 4, 0), 7 * flash, ICE[2], flash)
			c:Sparkle(goal + v3(0, 2, 0), 9 * flash, ICE[4], { wide = 1.4, z = 5 })
			local wave = 1 - U.ramp(a, 0.1, 0.5)
			c:Ring(CFrame.new(goal + v3(0, 0.15, 0)), 12 * U.burst(a, 0, 0.45), 0.8 * wave, ICE[3], { add = 0.4 })
			c:Light(goal + v3(4, 7, 4), ICE[3], 45, 4 * flash + 1.2 * floor)
			c:Shake(1.3 * (1 - U.ramp(a, 0.05, 0.4)))
			c:Flash(ICE[4], 0.5 * (1 - U.ramp(a, 0, 0.12)))
			c:Zoom(5 * (1 - U.ramp(a, 0, 0.3)))
			c:Debris(goal, 16, a / 0.9, 9, ICE[2], { up = 8, size = 0.8 })
			-- cold mist rolls outwards
			for i = 1, c:Count(20) do
				local gone = U.ramp(a, 0.3 + U.rnd(i, 7) * 0.3, 0.8 + U.rnd(i, 8) * 0.5)
				c:Smoke(goal + U.polar(i * 2.4, (5 + U.rnd(i, 9) * 3.4) * U.burst(a, 0.03, 0.5) + a, 0.5), U.range(i, 10, 0.7, 2.1) * U.pop(a, 0.03, 0.25), gone, FOG, MIST, nil, 0.85)
			end
		end

		-- shatter
		if b > 0 then
			local pop = 1 - U.ramp(b, 0.02, 0.2)
			c:Glow(goal + v3(0, 6, 0), 5 * pop, ICE[3], pop * 0.8)
			c:Shake(0.5 * pop)
			c:Ring(CFrame.new(goal + v3(0, 5, 0)) * CFrame.Angles(0.3, 0, 0.2), 9 * U.burst(b, 0, 0.4), 0.5 * (1 - U.ramp(b, 0.1, 0.4)), ICE[4], { from = 1, to = 6, taper = true, add = 0.5 })
			local shards = c:Count(26)
			for i = 1, shards do
				local k = b / U.range(i, 11, 0.5, 0.85)
				if k < 1 then
					local h = i / shards
					local d = U.polar(i * 2.4, 1, U.range(i, 12, -0.2, 0.7))
					local p = goal + v3(0, 1 + h * 11, 0) + d * U.burst(k, 0, 1.2) * U.range(i, 13, 3, 7.5) - v3(0, k * k * (2 + h * 8), 0)
					local axis = v3(math.sin(i + k * 6), math.cos(i * 2 + k * 5), math.sin(i * 3)).Unit
					local s = U.range(i, 14, 0.8, 2.4) * (1 - k) ^ 0.6
					if p.Y > 0 then
						c:Crystal(p - axis * s * 0.6, p + axis * s, s * 0.3, ICE, { sides = 4, waist = 0.4 })
					end
				end
			end
			for i = 1, c:Count(18) do
				local k = (b - U.rnd(i, 15) * 0.3) / 0.55
				if k > 0 and k < 1 then
					c:Sparkle(goal + U.polar(i * 2.4, U.range(i, 16, 1, 6), U.range(i, 17, 1, 11) - k * 2), 0.9 * math.sin(math.pi * k), ICE[4])
				end
			end
		end
	end,
}
