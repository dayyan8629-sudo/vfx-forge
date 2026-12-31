-- Fireball: gathers in the hand, flies to the target and bursts. Pass option To (a position or a part).
-- Without To it flies 24 studs forward (-Z). It always lands at the Hit cue, whatever the distance.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local FIRE = { hex("A3200C"), hex("FF6A0F"), hex("FFC22E"), hex("FFF9D6") }
local SMOKE, SOOT = hex("5A2A2A"), hex("2B1719")
local GO, HIT = 0.26, 0.62
local HEAT = { { 0, hex("FFC22E") }, { 0.15, hex("FF7A14") }, { 0.4, hex("A8391E") }, { 0.8, hex("5A2A2A") } }
local SHADE = { { 0, hex("FF6A0F") }, { 0.15, hex("B52A0C") }, { 0.4, hex("551B1A") }, { 0.8, hex("2B1719") } }

return {
	Duration = 1.6,
	Cues = { Fire = GO, Hit = HIT },
	Hold = { { HIT + 0.03, 0.04 } },
	Preview = { Eye = v3(26, 9, -8), Look = v3(0, 3.4, -12), Dummy = { v3(0, 0, 1.5), v3(0, 0, -24) } },
	Draw = function(c, t, o)
		local from = v3(0, 3, 0)
		local to = c:Target(v3(0, 3, -24))
		local way = to - from
		local far = way.Magnitude
		local dir = if far > 0.1 then way.Unit else -Vector3.zAxis
		local function at(q)
			return from + way * q + v3(0, math.sin(math.pi * math.clamp(q, 0, 1)) * far * 0.05, 0)
		end

		-- gather
		local charge = U.ramp(t, 0, GO) * (1 - U.ramp(t, GO, GO + 0.04))
		if charge > 0.02 then
			c:Ball(from, 0.75 * charge, FIRE[4])
			c:Ball(from - (c.cam - from).Unit * 0.5, 1.05 * charge, FIRE[2])
			for i = 1, c:Count(8) do
				local k = (t * 3.4 + U.rnd(i, 1)) % 1
				local d = v3(math.cos(i * 2.4), math.sin(i * 2.4), math.sin(i * 1.3) * 0.6)
				local p = from + d * 3 * (1 - k)
				c:Line(p, p + d * 0.9, 0, 0.22 * charge * k, FIRE[3], { add = 0.5 })
			end
			c:Light(from, FIRE[2], 14, 2 * charge)
		end
		-- muzzle ring
		local kick = (t - GO) / 0.22
		if kick > 0 and kick < 1 then
			local face = CFrame.lookAt(from + dir * 1.2, from + dir * 5) * CFrame.Angles(math.pi / 2, 0, 0)
			c:Ring(face, 0.6 + U.burst(kick, 0, 1) * 2.4, 0.5 * (1 - kick), FIRE[3], { add = 0.4 })
		end

		-- flight
		local q = math.clamp((t - GO) / (HIT - GO), 0, 1)
		if t > GO and t < HIT + 0.18 then
			local old = math.clamp((t - 0.2 - GO) / (HIT - GO), 0, 1)
			local thin = 1 - U.ramp(t, HIT, HIT + 0.18)
			c:Trail(at, old, q, 2.1 * thin, FIRE)
			if t < HIT then
				local p = at(q)
				for i = 1, 7 do
					local ang = i * 0.898
					local out = v3(math.cos(ang), math.sin(ang), 0)
					c:Flame(p + out * 0.45, (out * 0.45 - dir * 1.2).Unit, 2.6 + math.sin(t * 60 + i * 2) * 0.6, 0.9, FIRE, t * 30 + i)
				end
				c:Ball(p, 0.95, FIRE[3])
				c:Ball(p + (c.cam - p).Unit * 0.35, 0.72, FIRE[4])
				c:Light(p, FIRE[2], 20, 3)
			end
			for i = 1, c:Count(12) do
				local s = (i - 0.5) / 12 * 0.95
				local k = (q - s) * 2.2
				if k > 0 and k < 1 then
					c:Ball(at(s) + U.polar(i * 2.4, 0.4 + k * 1.2, math.sin(i) * 0.8 - k), 0.2 * (1 - k), FIRE[3])
				end
			end
		end

		-- burst
		local a = t - HIT
		if a <= 0 then
			return
		end
		local flash = 1 - U.ramp(a, 0.03, 0.18)
		c:Sparkle(to, 6 * flash, FIRE[4], { wide = 1.2, z = 3, fat = 0.22 })
		c:Glow(to, 7 * flash, FIRE[2], flash)
		c:Light(to + v3(0, 2, 2), FIRE[2], 32, 4 * (1 - U.ramp(a, 0.05, 0.5)))
		c:Shake(0.7 * (1 - U.ramp(a, 0.04, 0.3)))
		local puffs = c:Count(22)
		for i = 1, puffs do
			local y = i / puffs * 2 - 1
			local flat = math.sqrt(1 - y * y * 0.98)
			local d = v3(math.cos(i * 2.4) * flat, y, math.sin(i * 2.4) * flat)
			local p = to + d * 2.7 * U.burst(a, 0, 0.35) + v3(0, a * 1.4, 0) - dir * a * 1.5
			local age = a + (U.rnd(i, 2) - 0.5) * 0.12
			local gone = U.ramp(a, 0.32 + U.rnd(i, 3) * 0.25, 0.65 + U.rnd(i, 4) * 0.28)
			c:Smoke(p, U.range(i, 5, 0.9, 1.7) * (22 / puffs) ^ 0.4 * U.pop(a, 0, 0.18), gone, U.grad(SHADE, age), U.grad(HEAT, age), if a < 0.16 and i % 2 == 0 then FIRE[4] else nil)
		end
		-- tongues shoot past the target
		for i = 1, 9 do
			local ang = i / 9 * 6.283
			local d = (v3(math.cos(ang), math.sin(ang), 0) * 0.9 + dir * U.range(i, 6, 0, 0.8)).Unit
			local k = U.burst(a, 0, 0.3)
			c:Flame(to + d * (1 + k * 2.5), d, U.range(i, 7, 2, 4) * math.sin(math.pi * math.min(a / 0.38, 1)), 1.2, FIRE, t * 14 + i)
		end
		c:Ring(CFrame.lookAt(to, to + dir) * CFrame.Angles(math.pi / 2, 0, 0), 5.4 * U.burst(a, 0, 0.35), 0.5 * (1 - U.ramp(a, 0.08, 0.36)), FIRE[3], { add = 0.5 })
		c:Debris(to - v3(0, 1, 0), 12, a / 0.8, 6.5, SMOKE, { up = 5, size = 0.55 })
		for i = 1, c:Count(16) do
			local k = a / U.range(i, 8, 0.4, 0.9)
			if k < 1 then
				local p = to + U.polar(i * 2.4, U.burst(k, 0, 1) * U.range(i, 9, 3, 6.5), U.range(i, 10, -1, 4) * k + k * 1.5)
				c:Ball(p, 0.15 * (1 - k), if i % 2 == 0 then FIRE[3] else FIRE[2])
			end
		end
	end,
}
