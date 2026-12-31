-- A storm crown closes in above the target, the air goes quiet, then one huge bolt splits the ground.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local HOT, ICE, VOLT = hex("FFFDF0"), hex("9BE8FF"), hex("2F8BFF")
local VIOLET, NIGHT, ROCK = hex("5B35C4"), hex("1C1450"), hex("5A5678")
local GOLD = hex("FFD84A")

local HIT = 0.62
local TOP = 15

-- jagged path from a to b; a new shape for every seed
local function zigzag(a, b, n, rough, seed)
	local pts = {}
	for i = 0, n do
		local k = i / n
		local wild = rough * math.sin(math.pi * math.min(k * 1.15, 1)) ^ 0.5
		pts[i + 1] = a:Lerp(b, k) + v3(U.rnd(i, seed) - 0.5, (U.rnd(i, seed + 3) - 0.5) * 0.4, U.rnd(i, seed + 7) - 0.5) * 2 * wild
	end
	return pts
end

local function bolt(c, pts, w, color, o)
	for i = 1, #pts - 1 do
		local k0, k1 = (i - 1) / (#pts - 1), i / (#pts - 1)
		c:Line(pts[i], pts[i + 1], w(k0), w(k1), color, o)
	end
end

return {
	Duration = 1.9,
	Cues = { Warn = 0, Hit = 0.62 },
	Hold = { { 0.66, 0.05 } },
	Preview = { Eye = v3(0, 10, 36), Look = v3(0, 7.6, 0), Dummy = { v3(-10, 0, 2), v3(0, 0, 0) } },
	Draw = function(c, t)
		local a = t - HIT
		if a > 0 then
			c:Shake(1.1 * (1 - U.ramp(a, 0.05, 0.4)))
			c:Flash(ICE, 0.4 * (1 - U.ramp(a, 0, 0.1)))
		end
		local tick = math.floor(t * 20)

		-- storm crown: dark cloud ring that tightens and spins faster
		local crown = U.pop(t, 0, 0.3) * (1 - U.ramp(t, HIT + 0.3, HIT + 0.85))
		local tight = U.ramp(t, 0.1, HIT - 0.06)
		if crown > 0.02 then
			for i = 1, 14 do
				local late = 1 - U.ramp(t, HIT + 0.2 + U.rnd(i, 1) * 0.3, HIT + 0.5 + U.rnd(i, 1) * 0.35)
				local ang = i / 14 * 6.283 + t * 1.5 + tight * 3
				local r = U.lerp(7.5, 3.6, tight) + U.burst(a, 0, 0.4) * 2.5
				local size = U.range(i, 2, 1.3, 2.4) * crown * late
				c:Puff(U.polar(ang, r, TOP + U.range(i, 3, -0.5, 0.7)), size, NIGHT, if i % 4 == 0 then VOLT else VIOLET, 0.88, nil, 0.7)
			end
			c:Ring(CFrame.new(0, TOP - 1.4, 0), U.lerp(6.5, 3, tight), 0.45 * crown, ICE,
				{ from = t * 9, to = t * 9 + 4, taper = true, add = 0.6 })
		end

		-- telegraph: broken ring on the ground closes on the target
		local warn = U.window(t, 0, 0.15, HIT - 0.1, HIT)
		for i = 0, 2 do
			local ang = i * 2.094 - t * 4
			c:Ring(CFrame.new(0, 0.1, 0), U.lerp(8, 4.6, tight), 0.4 * warn, GOLD, { from = ang, to = ang + 1.45, taper = true, add = 0.4 })
			local d = U.polar(ang + 1.8, 1)
			c:Line(d * U.lerp(9.5, 5.6, tight) + v3(0, 0.1, 0), d * U.lerp(7.6, 3.6, tight) + v3(0, 0.1, 0), 0.8 * warn, 0, GOLD, { add = 0.4 })
		end
		-- thin feelers search for the ground; they stop just before the hit
		if t > 0.16 and t < HIT - 0.09 then
			for i = 1, 2 do
				local seed = tick * 5 + i
				local foot = U.polar(U.rnd(i, tick) * 6.28, 3.5 * (1 - tight), TOP - 2 - tight * 11)
				bolt(c, zigzag(U.polar(U.rnd(i, tick + 1) * 6.28, 2.5, TOP - 1), foot, 6, 1, seed), function(k) return 0.24 * (1 - k) + 0.04 end, ICE, { add = 0.8 })
			end
			c:Light(v3(0, TOP - 3, 5), VOLT, 30, 1.2 * U.rnd(tick, 4))
		end
		if a <= 0 then
			return
		end

		-- the bolt: strikes, then strikes again thinner on a new path
		local first = a < 0.17
		local power = if first then 1 else (1 - U.ramp(a, 0.2, 0.42)) * 0.62
		if power > 0.03 then
			local pts = zigzag(v3(0.8, TOP, 0), v3(0, 0, 0), 9, if first then 1.7 else 1.3, if first then 21 else 47)
			local function w(size)
				return function(k) return size * power * (0.75 + 0.6 * k) end
			end
			bolt(c, pts, w(4), VIOLET, { t0 = 0.45, z = -0.6 })
			bolt(c, pts, w(2.5), VOLT, { z = 0 })
			bolt(c, pts, w(1.5), ICE, { z = 0.7 })
			bolt(c, pts, w(0.85), HOT, { z = 1.4, add = 0.5 })
			-- side branches
			for i = 1, 6 do
				local from = pts[2 + i]
				local s = if i % 2 == 0 then 1 else -1
				local to = from + v3(s * U.range(i, 8, 3, 6.5), -U.range(i, 9, 1.5, 4), U.range(i, 10, -2, 2))
				local branch = zigzag(from, to, 4, 0.7, i * 9 + (if first then 0 else 5))
				bolt(c, branch, function(k) return 0.95 * power * (1 - k) end, VOLT, { z = 0.2 })
				bolt(c, branch, function(k) return 0.42 * power * (1 - k) end, HOT, { z = 0.9 })
			end
		end

		-- where it lands
		local flash = 1 - U.ramp(a, 0.05, 0.26)
		c:Glow(v3(0, 2, 0), 9 * flash, VOLT, flash)
		c:Sparkle(v3(0, 1.4, 2), 7 * flash, HOT, { wide = 1.7, z = 2 })
		c:Light(v3(0, 5, 4), ICE, 45, 5 * (1 - U.ramp(a, 0.08, 0.6)))
		local wave = 1 - U.ramp(a, 0.12, 0.5)
		c:Ring(CFrame.new(0, 0.12, 0), 10.5 * U.burst(a, 0, 0.45), 0.7 * wave, ICE, { add = 0.4 })
		c:Ring(CFrame.new(0, 0.1, 0), 9 * U.burst(a, 0, 0.5), 1.1 * wave, VIOLET, { from = 1, to = 5.4, taper = true })

		-- split ground: glowing cracks, dark slabs kicked up around them
		local crack = U.burst(a, 0, 0.12)
		local heat = 1 - U.ramp(a, 0.55, 1.15)
		for i = 1, 8 do
			local ang = i / 8 * 6.283 + U.rnd(i, 11) * 0.5
			local len = U.range(i, 12, 6, 11) * crack
			local pts = { v3(0, 0.08, 0) }
			for j = 1, 4 do
				ang += (U.rnd(i * 5 + j, 13) - 0.5) * 0.9
				pts[j + 1] = pts[j] + U.polar(ang, len / 4)
			end
			bolt(c, pts, function(k) return 1.5 * (1 - k) ^ 0.7 * heat end, VOLT, { z = 0.4 })
			bolt(c, pts, function(k) return 0.65 * (1 - k) ^ 0.7 * heat end, HOT, { z = 0.9 })
		end
		for i = 1, c:Count(15) do
			local ang = i * 2.4
			local up = U.pop(a, 0, 0.16) * (1 - U.ramp(a, 0.7 + U.rnd(i, 14) * 0.25, 1 + U.rnd(i, 14) * 0.25))
			local s = U.range(i, 15, 0.7, 1.7)
			c:Wedge(CFrame.new(U.polar(ang, U.range(i, 16, 2, 4.2), s * 0.4 * up)) * CFrame.Angles(0, -ang + 1.57, 0) * CFrame.Angles(-0.6, 0, U.rnd(i, 17) - 0.5),
				v3(s, s * 1.5, s) * up, ROCK, 0, true)
		end
		-- thrown splinters
		for i = 1, c:Count(18) do
			local k = a / U.range(i, 18, 0.45, 0.95)
			if k < 1 then
				local p = U.polar(i * 2.4, 1 + U.burst(k, 0, 1) * U.range(i, 19, 4, 9), 0.4 + k * (1 - k) * U.range(i, 20, 12, 30))
				if i % 2 == 0 then
					c:Block(CFrame.new(p) * CFrame.Angles(k * 9, i, k * 6), Vector3.one * 0.6 * (1 - k * k), ROCK, 0, true)
				else
					c:Sparkle(p, 0.9 * (1 - k), if i % 3 == 0 then GOLD else ICE)
				end
			end
		end
		-- low dust rolls outwards
		for i = 1, 22 do
			local gone = U.ramp(a, 0.12 + U.rnd(i, 21) * 0.2, 0.4 + U.rnd(i, 22) * 0.4)
			c:Puff(U.polar(i / 22 * 6.283 + U.rnd(i, 24) * 0.25, U.range(i, 25, 5.4, 7.2) * U.burst(a, 0.02, 0.45) + a * 1.5, 0.3), U.range(i, 23, 0.8, 1.9) * U.pop(a, 0.03, 0.3) * (1 - gone), NIGHT, VIOLET:Lerp(NIGHT, 0.35 + 0.5 * U.ramp(a, 0.1, 0.6)), 0.88, nil, 0.55)
		end
		-- leftover arcs crawl over the slabs
		if a > 0.3 and a < 1.05 then
			for i = 1, 3 do
				if U.rnd(i, tick) > 0.35 then
					local s = U.rnd(i, tick + 9) * 6.28
					bolt(c, zigzag(U.polar(s, 2, 0.6), U.polar(s + 1.1, 4.4, 0.5), 4, 0.6, tick + i * 11), function() return 0.18 * heat + 0.03 end, ICE, { z = 0.6, add = 0.7 })
				end
			end
		end
	end,
}
