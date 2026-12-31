-- Level up: gold ribbons wind up around the player and burst into a star over the head.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local GOLD = { hex("B8560A"), hex("FFAE1A"), hex("FFE36B"), hex("FFFDEB") }
local PARTY = { hex("FF5C9A"), hex("4FD8FF"), hex("FFD93B"), hex("8CF06A") }
local STAR = 0.72

return {
	Duration = 2.1,
	Cues = { Start = 0.02, Star = STAR },
	Preview = { Eye = v3(0, 7.5, 22), Look = v3(0, 5.2, 0), Dummy = { v3(0, 0, 0) } },
	Draw = function(c, t)
		local a = t - STAR
		-- floor ring opens, light rises
		local floor = U.pop(t, 0, 0.3) * (1 - U.ramp(t, 1.3, 1.75))
		c:Ring(CFrame.new(0, 0.1, 0), 3.7 * floor, 0.34 * floor, GOLD[3], { add = 0.4 })
		c:Ring(CFrame.new(0, 0.08, 0), 4.3 * floor, 0.14 * floor, GOLD[2], { add = 0.4 })
		for i = 1, 12 do
			local d = U.polar(i / 12 * 6.283 + t * 0.8, 1)
			c:Line(d * 3.9 * floor + v3(0, 0.1, 0), d * (4.6 + 0.5 * (i % 2)) * floor + v3(0, 0.1, 0), 0.42 * floor, 0, GOLD[2], { add = 0.3 })
		end
		for i = 1, c:Count(9) do
			local k = (t * 0.9 + U.rnd(i, 1)) % 1
			local p = U.polar(i * 2.4, 3, k * 5)
			c:Line(p, p + v3(0, 3.4, 0), 0.32 * floor * math.sin(math.pi * k), 0, GOLD[3], { t0 = 0.35, t1 = 1, add = 1 })
		end
		c:Light(v3(0, 4, 3), GOLD[2], 20, 1.8 * floor)

		-- two ribbons climb and close in over the head
		if t < STAR + 0.3 then
			for i = 0, 1 do
				local function at(q)
					local k = math.clamp(q, 0, 1)
					local ang = k * 8.5 + i * math.pi
					return U.polar(ang, 3.3 * (1 - k ^ 2.2), 0.4 + 8 * k)
				end
				local q = U.ramp(t, 0.05, STAR)
				c:Trail(at, math.max(0, U.ramp(t - 0.26, 0.05, STAR)), q, 1.25 * (1 - U.ramp(a, 0, 0.25)), GOLD)
				if a < 0 then
					c:Sparkle(at(q), 1.3, GOLD[4])
				end
			end
		end

		-- the star
		local top = v3(0, 8.4 + 0.35 * math.sin(t * 4), 0)
		if a > 0 then
			local size = 1.9 * U.pop(a, 0, 0.22) * (1 - U.ramp(a, 0.95, 1.2))
			local flash = 1 - U.ramp(a, 0.03, 0.25)
			c:Glow(top, 5.5 * flash, GOLD[2], flash)
			c:Star(top, size, (1 - U.burst(a, 0, 0.5)) * -3 + math.sin(a * 5) * 0.1, GOLD[3], GOLD[1])
			-- rays turn behind it
			for i = 1, 10 do
				local ang = i / 10 * 6.283 + t * 0.7
				local look = (c.cam - top).Unit
				local right = Vector3.yAxis:Cross(look).Unit
				local d = right * math.cos(ang) + look:Cross(right) * math.sin(ang)
				local back = top - look * 1.2
				local s = U.burst(a, 0, 0.3) * (1 - U.ramp(a, 0.75, 1.1))
				c:Line(back + d * 1.6 * s, back + d * (3.6 + (i % 2) * 1.5) * s, 0.75 * s, 0, if i % 2 == 0 then GOLD[3] else GOLD[2], { add = 0.2 })
			end
			c:Ring(CFrame.new(top) * CFrame.Angles(math.pi / 2, 0, 0), 5.5 * U.burst(a, 0, 0.45), 0.45 * (1 - U.ramp(a, 0.1, 0.45)), GOLD[4], { add = 0.5 })
			-- paper confetti: flies out, then flutters down
			for i = 1, c:Count(34) do
				local k = a / U.range(i, 2, 0.8, 1.35)
				if k < 1 then
					local p = top + U.polar(i * 2.4, U.burst(k, 0, 0.7) * U.range(i, 3, 2, 6.5) + math.sin(k * 9 + i) * 0.3, U.burst(k, 0, 0.5) * U.range(i, 4, -1, 3) - k * k * 5.5)
					c:Block(CFrame.new(p) * CFrame.Angles(k * 12 + i, i, k * 9), v3(0.42, 0.07, 0.26) * (1 - k ^ 4), PARTY[i % 4 + 1])
				end
			end
			for i = 1, c:Count(8) do
				local k = (a - U.rnd(i, 5) * 0.5) / 0.6
				if k > 0 and k < 1 then
					c:Sparkle(top + U.polar(i * 2.4, U.range(i, 6, 2, 4.5), U.range(i, 7, -4, 2)), 1.1 * math.sin(math.pi * k), GOLD[4])
				end
			end
		end
	end,
}
