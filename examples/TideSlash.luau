-- Water katana cut: a heavy crescent of water sweeps round the front (-Z), then breaks into drops.
-- Option: Flip = true mirrors it, for the second hit of a combo.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local SEA = { hex("0C2C7A"), hex("1C86E8"), hex("6FE3FF"), hex("F6FFFF") }
local FOAM = hex("DFFBFF")

return {
	Duration = 0.85,
	Cues = { Hit = 0.14 },
	Hold = { { 0.17, 0.045 } },
	Preview = { Eye = v3(5, 13, 17), Look = v3(0, 2.4, -2.5), Dummy = { v3(0, 0, 0) } },
	Draw = function(c, t, o)
		local flip = if o.Flip then -1 else 1
		local swing = U.burst(t, 0.03, 0.3)
		local gone = U.ramp(t, 0.24, 0.62)
		local a1 = 0.9 - swing * 4.6 -- the blade
		local a0 = 0.9 - U.burst(t, 0.12, 0.6) * 4.3 -- the end of the tail follows
		c:With(CFrame.new(0, 3, 0) * CFrame.Angles(0.12, 0, flip * 0.42), 1, function()
			local function turn(a)
				return if flip == 1 then a else math.pi - a
			end
			c:Slash(CFrame.new(), 7.4, 3.6 * (1 - gone) * U.ramp(t, 0.03, 0.09), turn(a0), turn(a1), SEA)
			-- thin streams outside and inside the main body give it speed
			for i, s in { { 8.2, 0.5, 0.35 }, { 5, 0.7, -0.4 }, { 8.8, 0.22, 0.8 } } do
				local lag = i * 0.05
				c:Slash(CFrame.new(0, s[3], 0), s[1], s[2] * (1 - U.ramp(t, 0.3, 0.7)),
					turn(0.9 - U.burst(t, 0.1 + lag, 0.6) * 4.1), turn(0.9 - U.burst(t, 0.03 + lag, 0.34) * 4.4), { SEA[2], SEA[3], SEA[4], SEA[4] })
			end
			-- crests torn off the outside edge
			for i = 1, 9 do
				local at = 0.4 - i / 9 * 3.7
				local k = (t - 0.05 - i * 0.017) / 0.42
				if k > 0 and k < 1 then
					local out = U.polar(turn(at), 1)
					local along = U.polar(turn(at - 1.2), 1)
					local s = math.sin(math.pi * k ^ 0.6) * U.range(i, 1, 0.7, 1.4)
					local p = out * (7 + k * 1.6)
					c:Flow({ p - along * s, p + out * s * 0.8 + v3(0, s * 0.5, 0), p + out * s * 1.5 + along * s * 1.6 + v3(0, s * 0.7, 0) },
						function(q) return math.sin(math.pi * q ^ 0.6) * 1.1 * s * (1 - k * 0.6) end, { SEA[2], SEA[2], SEA[3], SEA[4] })
				end
			end
			-- glint on the edge at full speed
			c:Sparkle(U.polar(turn(a1), 6.9), 2.6 * U.window(t, 0.05, 0.12, 0.17, 0.3), FOAM, { wide = 1.3, z = 1.5 })
		end)
		-- drops keep the direction of the cut
		for i = 1, c:Count(24) do
			local k = (t - 0.1 - U.rnd(i, 3) * 0.12) / U.range(i, 4, 0.35, 0.6)
			if k > 0 and k < 1 then
				local ang = 0.5 - U.rnd(i, 5) * 4
				local p = U.polar(if flip == 1 then ang else math.pi - ang, 6.4 + U.burst(k, 0, 1) * U.range(i, 6, 1.5, 4.5), U.range(i, 7, 2, 4.6) + k * 1.6 - k * k * 4.5)
				if p.Y > 0.1 then
					c:Ball(p, U.range(i, 8, 0.1, 0.27) * (1 - k * k), if i % 3 == 0 then SEA[4] else SEA[3])
				end
			end
		end
		-- the floor answers: a wet ring in front
		local wet = U.window(t, 0.1, 0.16, 0.3, 0.7)
		c:Ring(CFrame.new(0, 0.08, 0), 5 + U.burst(t, 0.1, 0.6) * 3.4, 0.3 * wet, SEA[3], { from = -0.2, to = -2.95, taper = true, add = 0.4 })
		c:Light(v3(0, 4, -5), SEA[3], 18, 2 * wet)
		c:Shake(0.25 * (1 - U.ramp(t, 0.16, 0.34)) * U.ramp(t, 0.1, 0.14))
	end,
}
