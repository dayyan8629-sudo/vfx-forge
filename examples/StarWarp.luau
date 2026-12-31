-- A robot sinks into a portal, turns into a shooting star and lands out of a second portal.
-- Options: Distance (studs along +X, default 15), Actor = false to leave the robot out
-- (use that when you teleport a real character: hide it at 1.35 s, show it at 2.4 s).
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local WHITE, CYAN, BLUE = hex("F6FFFF"), hex("2FF0FF"), hex("1F5BFF")
local DEEP, PINK, GOLD, AMBER = hex("0B1470"), hex("FF4FA3"), hex("FFE03A"), hex("F59A12")
local ARMOR, SHADOW, JOINT = hex("D9CCF5"), hex("9A8AD0"), hex("2C2358")

local function robot(c, ghost, crouch)
	local function box(x, y, z, sx, sy, sz, color, rx, rz)
		c:Block(CFrame.new(x, y, z) * CFrame.Angles(rx or 0, 0, rz or 0), v3(sx, sy, sz),
			if ghost > 0 then color:Lerp(CYAN, 0.35 + ghost * 0.5) else color, ghost * 0.45, ghost < 0.5)
	end
	local function glow(x, y, z, sx, sy, sz, rx, rz)
		c:Block(CFrame.new(x, y, z) * CFrame.Angles(rx or 0, 0, rz or 0), v3(sx, sy, sz), CYAN, ghost * 0.4)
	end
	local d = -crouch
	-- body
	box(0, 5.5 + d, 0, 1.9, 1.5, 1.3, ARMOR)
	box(0, 5.2 + d, 0.6, 1, 1.1, 0.4, SHADOW, -0.2)
	glow(0, 5.75 + d, 0.76, 0.75, 0.2, 0.2)
	box(0, 4.4 + d, 0, 1.1, 0.8, 0.9, JOINT)
	box(0, 3.85 + d, 0.05, 1.6, 0.6, 1.1, ARMOR)
	-- head
	box(0, 6.65 + d, 0.2, 0.75, 0.7, 0.9, ARMOR)
	glow(0, 6.65 + d, 0.67, 0.55, 0.16, 0.08)
	-- back fins
	for s = -1, 1, 2 do
		box(s * 0.8, 7 + d, -0.9, 0.22, 2.4, 0.4, JOINT, -0.25, -s * 0.15)
		box(s * 0.35, 6.6 + d, -0.9, 0.18, 1.7, 0.3, SHADOW, -0.25, -s * 0.05)
	end
	for s = -1, 1, 2 do
		-- shoulder, arm, blade
		box(s * 1.95, 6.1 + d, 0, 1.7, 1.25, 1.5, ARMOR, 0, s * 0.22)
		box(s * 2.1, 6.85 + d, 0, 1.3, 0.35, 1.2, SHADOW, 0, s * 0.22)
		glow(s * 2, 6.05 + d, 0.78, 0.8, 0.24, 0.08, 0, s * 0.22)
		box(s * 2.45, 4.95 + d, 0.05, 0.65, 1.2, 0.7, JOINT, 0, s * 0.2)
		box(s * 2.75, 3.95 + d, 0.3, 0.9, 1.4, 1, ARMOR, -0.3, s * 0.15)
		glow(s * 2.75, 4 + d, 0.86, 0.3, 0.7, 0.08, -0.3, s * 0.15)
		c:Tri(v3(s * 2.6, 3.3 + d, 0.75), v3(s * 3.15, 3.35 + d, 0.75), v3(s * 3.8, 0.7 + d * 0.5, 1.7), 0.12, CYAN, ghost * 0.4)
		-- leg: bends when crouching
		local kneeZ = 0.35 + crouch * 0.45
		box(s * 0.95, 3 + d * 0.8, kneeZ * 0.5, 0.75, 1.5, 0.9, JOINT, -kneeZ * 0.7, s * 0.2)
		box(s * 1.15, 2.7 + d * 0.65, kneeZ + 0.25, 0.9, 0.9, 0.5, ARMOR, -0.2, s * 0.15)
		box(s * 1.35, 1.35 + d * 0.3, kneeZ * 0.7, 0.95, 1.9, 1.05, ARMOR, 0.15, s * 0.12)
		glow(s * 1.35, 1.6 + d * 0.3, kneeZ * 0.7 + 0.55, 0.3, 0.8, 0.08, 0.15, s * 0.12)
		box(s * 1.5, 0.25, 0.35, 1.1, 0.5, 1.9, SHADOW)
	end
end

local function portal(c, x, k, t, kick)
	if k <= 0.02 then
		return
	end
	local r = 3.5 * k * (1 + kick * 0.15)
	local base = CFrame.new(x, 0.08, 0)
	c:Disc(v3(x, 0.05, 0), r * 0.95, DEEP)
	c:Glow(v3(x, 0.2, 0), r * 1.1, BLUE, 0.35)
	for i = 0, 11 do
		-- spiral arms winding into the middle
		local a0 = i * math.pi / 6 + t * 7
		local pts = {}
		for j = 0, 5 do
			local q = j / 5
			pts[j + 1] = base * U.polar(a0 - q * 2.6, r * (0.97 - q * (0.55 + (i % 3) * 0.14)), 0.02 + i * 0.004)
		end
		c:Ribbon(pts, function(q) return (0.5 - (i % 3) * 0.13) * (1 - q) ^ 0.7 * (0.35 + q) * 1.5 * k end,
			({ CYAN, WHITE, BLUE })[i % 3 + 1])
	end
	c:Ring(base, r * 1.02, 0.3 * k, WHITE, { from = t * 5, to = t * 5 + 4.4, taper = true, z = 0.1 })
	c:Ring(base, r * 1.12, 0.22 * k, PINK, { from = t * 5 + 2, to = t * 5 + 5, taper = true })
	c:Ring(base, r * 1.16, 0.26 * k, CYAN, { from = t * 4 + 4, to = t * 4 + 7, taper = true })
	c:Light(v3(x, 2, 3), CYAN, 16, 0.9 * k)
end

-- the pink, white, cyan and blue trail
local function rainbow(c, pts, w)
	local bands = { { PINK, -0.42 }, { WHITE, -0.16 }, { CYAN, 0.14 }, { BLUE, 0.42 } }
	for i, b in bands do
		local p = {}
		for j, q in pts do
			p[j] = q + v3(0, b[2] * w * (j - 1) / (#pts - 1), 0)
		end
		c:Ribbon(p, function(k) return w * 0.42 * math.sin(math.pi * (0.04 + 0.86 * k ^ 0.8)) end, b[1], { z = i * 0.5 })
	end
end

return {
	Duration = 4,
	Cues = { Leave = 1.12, Arrive = 2.72 },
	Draw = function(c, t, o)
		c:Shake(0.45 * U.ramp(t, 2.68, 2.73) * (1 - U.ramp(t, 2.76, 3.1)))
		local dist = o.Distance or 15
		local actor = o.Actor ~= false

		portal(c, 0, U.ramp(t, 0.35, 0.8) * (1 - U.ramp(t, 1.75, 2.05)), t, 0)
		portal(c, dist, U.ramp(t, 1.55, 2.05) * (1 - U.ramp(t, 3.05, 3.55)), t, U.window(t, 2.7, 2.8, 2.85, 3.1))

		-- where the star is: two turns up round the robot, then a long arc across
		local function star(q)
			if q < 1.45 then
				local k = math.clamp((q - 0.72) / 0.73, 0, 1)
				local a = -0.5 + k * 11
				local r = 3.9 * (1 - U.ramp(k, 0.45, 1) * 0.95)
				return v3(math.cos(a) * r, 1.6 + k * 6.4, math.sin(a) * r)
			end
			local k = math.clamp((q - 1.45) / 0.7, 0, 1)
			k = k * k * (1.6 - 0.6 * k)
			return v3(k * dist, 8 + math.sin(k * math.pi) * 3 - k * k * 7, 0)
		end
		if t > 0.75 and t < 2.65 then
			local trail = 0.44 * (1 - U.ramp(t, 2.12, 2.6))
			local pts = {}
			for j = 0, 13 do
				pts[j + 1] = star(U.lerp(t - trail, math.min(t, 2.15), j / 13))
			end
			if trail > 0.03 then
				rainbow(c, pts, 1.7 * U.ramp(t, 0.72, 0.95) * (1 - U.ramp(t, 2.3, 2.6)))
			end
			if t < 2.17 then
				local big = 1.15 * U.pop(t, 0.75, 1)
				c:Star(star(t) + v3(0, 0, 0.5), big, math.sin(t * 9) * 0.35, GOLD, AMBER)
				c:Light(star(t) + v3(0, 0, 2), GOLD, 12, 1.5)
			end
		end

		-- column of light at each jump point
		for i, w in { { 0, U.window(t, 1.25, 1.4, 1.5, 1.75) }, { dist, U.window(t, 2.1, 2.22, 2.35, 2.55) } } do
			local x, k = w[1], w[2]
			if k > 0.02 then
				c:Rod(v3(x, 0, 0), v3(x, 7 * k, 0), 0.75 * k, CYAN, 0.35)
				c:Rod(v3(x, 0, 0), v3(x, 7.5 * k, 0), 0.4 * k, WHITE)
				c:Sparkle(v3(x, 0.6, 2), 3 * k, WHITE)
			end
		end

		if actor then
			-- leaving
			local go = U.ramp(t, 0.8, 1.1)
			local shrink = 1 - U.ramp(t, 1.12, 1.4)
			if shrink > 0.03 then
				c:With(CFrame.new(0, (1 - shrink) * 2, 0) * CFrame.Angles(0, 0.45 + (1 - shrink) * 3, 0), shrink, function()
					robot(c, go, 0.35 + U.window(t, 0.3, 0.7, 0.8, 1.1) * 0.4)
				end)
			end
			-- arriving: drops from the light, lands in a crouch, stands up
			if t > 2.28 then
				local solidify = 1 - U.ramp(t, 2.4, 2.6)
				local fall = math.clamp((t - 2.42) / 0.3, 0, 1)
				local land = U.window(t, 2.7, 2.76, 2.86, 3.15)
				c:With(CFrame.new(dist, 4.6 * (1 - fall * fall), 0) * CFrame.Angles(0, -0.12, 0), U.pop(t, 2.28, 2.45), function()
					robot(c, solidify, 0.3 + land * 1.5)
				end)
			end
		end

		-- landing: blades of light burst out of the portal
		local hit = (t - 2.72) / 0.42
		if hit > 0 and hit < 1 then
			local up = math.sin(math.pi * hit ^ 0.5)
			for i = 1, 14 do
				local a = i / 14 * 6.283 + 0.1
				local b = v3(dist, 0, 0) + U.polar(a, 3.2)
				local tip = b + U.polar(a, 3.6 * up, U.range(i, 1, 2.5, 6) * up)
				local side = U.polar(a + math.pi / 2, 0.75)
				c:Tri(b - side, b + side, tip, 0.1, if i % 3 == 0 then WHITE elseif i % 3 == 1 then CYAN else BLUE)
				c:Line(b, tip, 0.55 * up, 0, WHITE, { z = 0.2 })
			end
		end
		local wave = (t - 2.74) / 0.8
		if wave > 0 and wave < 1 then
			c:Ring(CFrame.new(dist, 0.12, 0), 3.5 + U.burst(wave, 0, 1) * 4, 0.32 * (1 - wave), CYAN, { add = 0.4 })
			c:Ring(CFrame.new(dist, 0.1, 0), 3.5 + U.burst(wave, 0, 1) * 3.4, 0.2 * (1 - wave), PINK, { add = 0.4 })
		end
		-- curls that peel off after the landing
		local curl = U.window(t, 2.95, 3.1, 3.2, 3.45)
		if curl > 0.02 then
			for s = -1, 1, 2 do
				local b = v3(dist + s * 3.6, 0.4, 0.6)
				local pts = { b, b + v3(s * 1.7, 0.5, 0), b + v3(s * 2.9, 1.9, 0), b + v3(s * 2.1, 2.9, 0), b + v3(s * 1.4, 2.1, 0) }
				rainbow(c, pts, 0.9 * curl)
			end
		end

		-- little stars and sparkles
		for i = 1, c:Count(20) do
			local late = i > 9
			local t0 = if late then 2.35 + U.rnd(i, 3) * 0.5 else 0.95 + U.rnd(i, 3) * 0.6
			local k = (t - t0) / U.range(i, 4, 0.7, 1.05)
			if k > 0 and k < 1 then
				local p = v3(if late then dist else 0, 0, 0) + U.polar(i * 2.4, 2.4 + U.burst(k, 0, 1) * 2.8, 1 + U.range(i, 5, 1, 6) * k + 0.6)
				local s = math.sin(math.pi * k)
				if i % 4 == 0 then
					c:Star(p, 0.42 * s, k * 4, GOLD, AMBER)
				else
					c:Sparkle(p, 0.75 * s, if i % 3 == 0 then PINK elseif i % 3 == 1 then WHITE else GOLD)
				end
			end
		end
	end,
}
