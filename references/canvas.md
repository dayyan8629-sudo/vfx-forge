# Canvas reference

An effect module returns:

```lua
return {
	Duration = 1.4,
	Cues = { Hit = 0.4 }, -- optional: named moments for damage and sound
	Hold = { { 0.43, 0.05 } }, -- optional hit-stop: at 0.43 s the picture freezes for 0.05 s
	Preview = { Eye = v3(0, 8, 26), Look = v3(0, 3.5, 0), Dummy = { v3(-6, 0, 0) } }, -- optional
	Draw = function(c, t, o) end, -- c canvas, t seconds since start, o the options given to Play
}
```

`Draw` must draw everything visible at time `t`, from `t` alone. Keep no state between frames and
never call `math.random`, `task` or `Instance.new`; use `U.rnd(i, salt)` for variety. Then it can be
sped up, looped, rewound and previewed. Origin is the ground point, +Y up, units are studs.
Colours: make them once at the top with `U.hex("4FB8FF")`.

**Loops** (aura, shield, charge): add `Loop = true`. `t` then counts up for ever, so build everything from
`(t * speed + offset) % 1` or `math.sin`, and multiply sizes by `c.life` (0 to 1 while starting, 1 to 0
after `:Finish()`; times in `FadeIn`, `FadeOut`). `Duration` is the length of the preview.

`Preview` also takes `At` (where the effect plays), `Floor`, `Wall`, `Ambient` (colours), `Sun` (0-2).

## Solids (Parts)
`transp` 0-1. `lit = true` gives shaded plastic (rock, bone, armour); without it, flat glowing Neon.

| Call | Draws |
|---|---|
| `c:Ball(p, r, color, transp, lit)` | sphere |
| `c:Egg(cf, size, color, transp, lit)` | stretched sphere |
| `c:Block(cf, size, ...)`, `c:Wedge(cf, size, ...)` | box, ramp |
| `c:Rod(a, b, r, color, transp, lit)` | round bar between two points |
| `c:Disc(p, r, color, transp, lit)` | flat circle on the ground |
| `c:Tri(p1, p2, p3, thick, color, transp, lit)` | filled triangle (2 parts); shards, blades, faces |
| `c:Puff(p, r, dark, light, cap, hot, squash)` | cartoon smoke ball with lit top; `cap` 0.9, `hot` third colour, `squash` 0.6 = flat |
| `c:Star(p, r, spin, color, edge)` | chunky 5-point star (40 parts, use few) |
| `c:Glow(p, r, color, strength)` | soft halo behind p (9 parts) |
| `c:Light(p, color, range, brightness)` | PointLight; brightness 1-4, put it above and in front |

## Lines (Beams, always turned to the camera)
`o` may hold `c1` (end colour), `t0`, `t1` (transparency at start and end), `add` (0 paint, 1 light),
`z` (studs pulled towards the camera, to stack layers).

| Call | Draws |
|---|---|
| `c:Line(a, b, w0, w1, color, o)` | straight, width w0 to w1 |
| `c:Ribbon(points, width, color, o)` | smooth curve; `width` a number (pointed at both ends) or `function(k)` with k 0..1 |
| `c:Ring(cf, r, width, color, o)` | circle in cf's XZ plane; `o.from`, `o.to` in radians for an arc, `o.taper` for pointed ends |
| `c:Sparkle(p, size, color, o)` | 4-point flare; `o.wide`, `o.fat` |

`c:With(cf, scale, function() ... end)` moves, turns and scales everything drawn inside; use it to
build a creature or object once around its own origin. `c.cam` is the camera position in local space.

## Ready-made shapes
Start from these, then add your own touch. `pal` is `{ dark, main, light, hot }`; four different
tones, not one hue four times.

| Call | Draws |
|---|---|
| `c:Slash(cf, r, width, a0, a1, pal)` | blade swing in cf's XZ plane, sharp outside edge; move `a1` first (blade), `a0` after it (tail) |
| `c:Trail(at, q0, q1, width, pal)` | tail of a moving thing; `at(q)` returns its position |
| `c:Flow(points, width, pal, o)` | ribbon in four layers; `o.layers = {1, 2, 4}` is cheaper |
| `c:Flame(base, dir, len, width, pal, phase)` | one licking flame; `phase` like `t * 12 + i` |
| `c:Bolt(a, b, width, pal, { seed, rough, branches })` | lightning; `seed = math.floor(t * 15)` flickers |
| `c:Crystal(base, tip, r, pal, { sides, spin, waist })` | faceted spike: ice, crystal, stone (10-25 parts each) |
| `c:Smoke(p, r, gone, dark, light, hot, squash)` | puff that is eaten away into a crescent as `gone` goes 0 to 1 |
| `c:Debris(p, n, k, reach, color, { seed, up, size, lit })` | chips that fly and fall while `k` goes 0 to 1 |
| `c:Cracks(p, n, len, width, grow, heat, pal, seed)` | glowing ground cracks; `grow` opens, `heat` closes |

## Game feel (the whole screen)
| Call | Does |
|---|---|
| `c:Shake(strength)` | camera shake: 0.3 light, 1 heavy, 2 ultimate. Call it every frame with a falling number |
| `c:Zoom(degrees)` | negative pulls in before a hit, positive kicks out on it (up to about 8) |
| `c:Flash(color, strength)` | brightens the screen, at most 0.5 and under 0.15 s; one per effect |
| `c:Dim(strength)` | darkens the world behind an ultimate |

They weaken with distance and turn off for players with reduced motion. For moves used all the time
use a small `Shake` only.

## Adapting to the player
- `c:Count(n)`: how many of something to draw, lower on slow devices. Use it for every loop of small
  things. If the index sets the position (`i / n`), store the result first and divide by that.
- `c.detail`: 0.25-1, to leave out a whole layer.
- `c:Target(fallback)`: the point the game passed as `To`, in local space. For beams, projectiles, chains.

## Time helpers (U)
| Call | Gives |
|---|---|
| `U.ramp(t, a, b)` | 0 to 1, soft start and end |
| `U.burst(t, a, b)` | 0 to 1, fast then settling; for anything thrown |
| `U.pop(t, a, b)` | like burst with a small overshoot; for things appearing |
| `U.window(t, a, b, c, d)` | up a-b, hold, down c-d |
| `U.rnd(i, salt)`, `U.range(i, salt, lo, hi)` | repeatable random |
| `U.grad({ {0, col}, {0.4, col} }, t)` | colour over time |
| `U.polar(angle, radius, y)`, `U.lerp` | position on a circle, mix |

## Patterns

Layered ribbon (fire, water, energy): one path, three calls, dark and wide to light and thin.
```lua
c:Ribbon(pts, 2.4, DARK) c:Ribbon(pts, 1.4, MAIN, { z = 0.4 }) c:Ribbon(pts, 0.4, HOT, { z = 0.8 })
```
Even spread over a circle or ball: angle `i * 2.4` (golden angle).

Something that travels: write `local function at(q)` for the path, draw the head at `at(q)` and the
trail through `at(q - j * 0.03)`.

Piece by piece ending: `local gone = U.ramp(t, 1 + U.rnd(i, 5) * 0.3, 1.4 + U.rnd(i, 6) * 0.3)`, then radius `* (1 - gone)`.

Flicker (lightning, sparks): `local n = math.floor(t * 18)` and use `n` in the `rnd` salt.

Direction: aim along the CFrame's axis and let the game pass `CFrame.lookAt`. Moves cast forward
should run along -Z, which is where a character looks. State the axis in the first comment.

## Use in a game
Server decides and does damage, clients draw.
```lua
-- Script (server), after checking cooldown and range itself
remote:FireAllClients("FrostNova", root.CFrame * CFrame.new(0, -3, 0)) -- root is about 3 studs up

-- LocalScript
local VFX = require(game.ReplicatedStorage:WaitForChild("VFXEngine"))
remote.OnClientEvent:Connect(function(name, cf)
	VFX.Play(name, cf, { Scale = 1 })
end)

-- while the game loads, for moves used often: no stutter the first time
VFX.Preload("FrostNova")
```
| `Play` option | Meaning |
|---|---|
| `Scale`, `Speed`, `Loop` | size, speed, repeat |
| `Follow = part`, `Upright = true` | stays on a part, keeping its offset; ends if the part is removed. `Upright` ignores tilt |
| `To = position or part` | end point for effects that use `c:Target` |
| `OnCue = function(name) end` | runs at each cue, for hit reactions on the client |
| `Sounds = { Hit = "rbxassetid://..." }` | plays at that cue. A table works too: `{ Id = {a, b}, Volume, Pitch, Distance }` |
| `Detail = 0.25 to 1` | fixed detail; otherwise chosen from frame rate and distance |
| `OnFinished`, `Parent` | callback at the end, where the parts go |

The handle has `:Stop()`, `:Finish()` (fade a loop out), `:SetCFrame(cf)`, `:SetTarget(to)`, `:Seek(seconds)`.
Settings: `VFX.ScreenEffects = 0` turns shake and flash off (offer it in the settings menu), `VFX.Detail`,
`VFX.MaxDistance`.

Aura on a character:
```lua
local aura = VFX.Play("SoulAura", root.CFrame * CFrame.new(0, -3, 0), { Follow = root, Upright = true })
aura:Finish()
```
Damage should land at the hit: on the server, `task.wait(VFX.CueTime("FrostNova", "Hit"))`, then check range again.
(`Play` works only on clients, `CueTime` on both.) Hit-stop comes after the hit, so it does not shift that time.
Never let a client choose what the server broadcasts.

## Examples, by technique
| File | Look here for |
|---|---|
| `ToonBoom` | cartoon fireball, colour over time, dust ring |
| `SmokeBloom` | puff cloud, cooling colours, single wisp at the end |
| `VoidBeam` | beam with core, wraps and floor drag; an option for length |
| `EclipseDragon` | creature on a path, face from triangles, layered fire ribbon |
| `KoiLeap` | fish from eggs along a curve, splash, ripples |
| `GraveRise` | skeleton from rods, cracks, tentacles, many beats |
| `StarWarp` | portal, rainbow trail, object that dissolves and returns |
| `StormStrike` | lightning, telegraph, an ability with a warning, a quiet gap and a hit |
| `TideSlash` | melee slash with a tail, crests and drops; `Flip` for combos |
| `EmberShot` | projectile to a target, flames round a head, smoke that erodes |
| `FrostSpire` | ultimate: a run along the ground, crystals, a hold, a shatter |
| `SoulAura` | endless loop with a start and a fade-out, for `Follow` |
| `LevelUp` | reward: rising helix, star, confetti |
