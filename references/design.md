# Making it look good

## Timing
| Beat | Share of the time | What it needs |
|---|---|---|
| Anticipation | 15-30 % | things gather, shrink or go quiet; tells players where it will land |
| Impact | 1-4 frames | biggest shape, nearly white, light on the ground; arrives at once, never eases in |
| Follow-through | 25-40 % | thrown out fast, then slow (`burst`); colour cools |
| Dissipate | 30-40 % | shrinks piece by piece at different moments, darkest colours, ends empty |

- A tiny gap or collapse just before the hit makes it feel stronger than more size.
- Overlap beats: secondary shapes start 0.05-0.1 s after the main one.
- Things that die should shrink, not turn see-through. Fading looks cheap; shrinking looks drawn.
- Quick, repeated moves need short tails, or the screen fills up.

## Game feel
The hit is felt when several things happen on the same frame: shape at full size, light on the floor,
shake, a short hold, sound. Hold 0.04-0.07 s, one or two frames *after* the hit so the big picture is what
freezes. Shake falls to nothing within 0.4 s. A small `Zoom` in before and out on the hit makes an ultimate land.
Scale all of it with how rare the move is; a basic attack that shakes the screen hard gets turned off.

## Shape
- One big readable silhouette, a few medium shapes, many small ones. Roughly 1 : 4 : 20.
- Taper everything. Lines and ribbons that end in a point feel fast; blunt ends feel unfinished.
- Curves with a direction beat straight spokes. Break even spacing: vary length, angle and size
  with `rnd`, or it looks like a clock.
- Ribbons side by side with similar width read as grass or noodles. Use fewer, fatter ones and mix sizes.
- A creature or object needs its landmarks: head, jaw, eye, horns. Build those first and largest.

## Colour
- Four roles: near-white core (small area), main colour (largest), a second hue for edges, a dark for contrast.
- Shift hue as it cools: yellow, orange, red, brown. Not one hue getting dimmer.
- Bright only looks bright beside dark. Dark ribbons, rocks or smoke behind the glow do more than extra glow.
- If everything is bloom, nothing is. Keep white for the hit and thin cores.

## Layers that are easy to forget
Ground contact (cracks, dust, ring), a light that colours the floor, something behind the
main shape, and a few small bits that outlive the rest.

## Symptoms
| You see | Try |
|---|---|
| Weak hit | darker, emptier frames before it; reach full size within 2 frames; add a dark shape behind |
| Bright blob | cut `Glow` strength, lower `Light` brightness, make the outer layers darker |
| Flat | two or three ribbons on the same path, dark wide, main, thin light, each with a higher `z` |
| Plastic balls | more overlap, wider size range, squash them, fewer single balls in the open |
| Messy | remove a layer; group small bits by direction; keep the centre clear at the hit |
| Vanishes in a daylight map | additive light cannot show on bright ground: `add` 0, a dark outer layer, saturated main colour; check with `--bright` |
| Slash looks like a flat stick | roll the plane 25-40 degrees, and view it from `behind` and above like a player |
| Stiff | use `burst`/`pop` in place of `ramp`; add sway with `math.sin(t * speed + i)` |
| Mechanical | offset start times with `rnd(i, n) * 0.2`; break up even angles |
| Hard-edged glow | lower strength, or place it behind a solid shape |
| Ribbon colours flicker or show ticks | put more `z` between stacked ribbons (0.3 or more) |
| Laggy | fewer Rods/Balls first (each is a Part), then fewer ribbon points |

## Size and cost
A character is 5 studs tall. Melee hit: 4-8 studs. Ability: 10-16. Ultimate: 20 or more.
Pieces on screen at once: under 120 for something used all the time, under 250 for abilities,
under 500 for an ultimate. On phones halve that.
