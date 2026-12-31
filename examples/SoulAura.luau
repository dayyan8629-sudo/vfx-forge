-- Power-up aura that loops until :Finish(). Play it at the feet with { Follow = root, Upright = true }.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local SOUL = { hex("2A1066"), hex("7A2FF0"), hex("C58BFF"), hex("FBF2FF") }
local ROSE = hex("FF5FC8")

return {
	Loop = true, -- t keeps counting, so everything here repeats by itself
	Duration = 3, -- length of the preview
	FadeIn = 0.35,
	FadeOut = 0.45,
	Preview = { Eye = v3(0, 6.5, 19), Look = v3(0, 3.6, 0), Dummy = { v3(0, 0, 0) } },
	Draw = function(c, t)
		local on = c.life
		-- start: a ring snaps outwards
		local start = t / 0.4
		if start < 1 then
			c:Ring(CFrame.new(0, 0.1, 0), 6 * U.burst(start, 0, 1), 0.5 * (1 - start), SOUL[3], { add = 0.5 })
		end
		-- seal on the floor: two broken rings turning against each other, with teeth
		for i = 0, 2 do
			local a = i * 2.094
			c:Ring(CFrame.new(0, 0.08, 0), 3.5 * on, 0.3 * on, SOUL[2], { from = a + t * 1.1, to = a + t * 1.1 + 1.6, taper = true, add = 0.3 })
			c:Ring(CFrame.new(0, 0.1, 0), 2.7 * on, 0.16 * on, SOUL[3], { from = a - t * 1.7, to = a - t * 1.7 + 1.3, taper = true, add = 0.5 })
			local d = U.polar(a + t * 1.1 - 0.3, 1)
			c:Line(d * 3.2 * on + v3(0, 0.1, 0), d * 4.5 * on + v3(0, 0.1, 0), 0.6 * on, 0, SOUL[2], { add = 0.3 })
		end
		-- flames lick up around the body, each on its own clock
		for i = 1, c:Count(9) do
			local clock = t * 1.25 + U.rnd(i, 1)
			local k = clock % 1
			local seed = i + math.floor(clock) * 17
			local a = seed * 2.4
			local p = U.polar(a, U.range(seed, 2, 1.7, 2.5), 0.1 + k * 1.6)
			local grow = math.sin(math.pi * k ^ 0.8) * on
			c:Flame(p, (v3(0, 1, 0) - U.polar(a, 0.22)).Unit, U.range(seed, 3, 2.6, 5) * grow, 1.35 * grow, SOUL, t * 9 + i)
		end
		-- two souls circle the body, drawing ribbons
		for i = 0, 1 do
			local function at(q)
				local a = q * 3.6 + i * math.pi
				return v3(math.cos(a) * 2.7, 3.3 + math.sin(q * 2.3 + i * 2) * 1.7, math.sin(a) * 2.7)
			end
			c:Trail(at, t - 0.6 * on, t, 0.6 * on, if i == 0 then SOUL else { SOUL[1], ROSE, hex("FFB3E6"), SOUL[4] })
			c:Ball(at(t), 0.26 * on, SOUL[4])
		end
		-- embers rise
		for i = 1, c:Count(9) do
			local clock = t * 0.8 + U.rnd(i, 4)
			local k = clock % 1
			local seed = i + math.floor(clock) * 13
			c:Sparkle(U.polar(seed * 2.4 + k, 2.6 - k * 0.8, k * 7), 0.4 * math.sin(math.pi * k) * on, if i % 3 == 0 then ROSE else SOUL[3])
		end
		c:Light(v3(0, 2, 0), SOUL[2], 13, (1.5 + 0.25 * math.sin(t * 11)) * on)
	end,
}
