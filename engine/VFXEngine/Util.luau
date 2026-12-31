--!strict
-- Small maths helpers shared by every effect.
local U = {}

function U.clamp01(x: number): number
	return math.clamp(x, 0, 1)
end

function U.lerp(a: number, b: number, k: number): number
	return a + (b - a) * k
end

-- 0 before a, 1 after b, smooth in between
function U.ramp(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end

-- like ramp, but starts fast and settles (good for anything that explodes)
function U.burst(t: number, a: number, b: number): number
	local k = 1 - math.clamp((t - a) / (b - a), 0, 1)
	return 1 - k * k * k
end

-- like burst, but overshoots a little before it settles
function U.pop(t: number, a: number, b: number): number
	local k = math.clamp((t - a) / (b - a), 0, 1) - 1
	return 1 + 2.7 * k * k * k + 1.7 * k * k
end

-- fades in from a to b, holds, fades out from c to d
function U.window(t: number, a: number, b: number, c: number, d: number): number
	return U.ramp(t, a, b) * (1 - U.ramp(t, c, d))
end

-- repeatable random number 0..1, so an effect looks the same every time it plays
function U.rnd(i: number, salt: number?): number
	local x = math.sin(i * 127.1 + (salt or 0) * 311.7) * 43758.5453
	return x - math.floor(x)
end

function U.range(i: number, salt: number, lo: number, hi: number): number
	return lo + (hi - lo) * U.rnd(i, salt)
end

function U.hex(s: string): Color3
	local n = tonumber(s, 16) :: number
	return Color3.fromRGB(math.floor(n / 65536), math.floor(n / 256) % 256, n % 256)
end

-- colour from a list of {time, colour}
function U.grad(stops: { any }, t: number): Color3
	if t <= stops[1][1] then
		return stops[1][2]
	end
	for i = 2, #stops do
		if t < stops[i][1] then
			local a, b = stops[i - 1], stops[i]
			return a[2]:Lerp(b[2], (t - a[1]) / (b[1] - a[1]))
		end
	end
	return stops[#stops][2]
end

function U.polar(angle: number, radius: number, y: number?): Vector3
	return Vector3.new(math.cos(angle) * radius, y or 0, math.sin(angle) * radius)
end

return U
