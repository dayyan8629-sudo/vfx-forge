---
name: vfx-forge
description: Designs original, stylised Roblox VFX from a description or a reference video and builds them as code that needs no uploads, previewing every frame before Studio. Use whenever the user wants a VFX, visual effect, ability, ultimate, skill, slash, beam, explosion, impact, aura, portal, summon, spell, projectile, buff, teleport, reward or hit effect for Roblox, sends a clip or picture of an effect they like, or says an effect looks weak, flat, messy, cheap or laggy. Also for auras, level-ups and making an existing effect run smoothly. Not for character animation, UI, maps, or sound (use sound-forge for sound).
---

# VFX Forge

Every effect is one Luau module that draws the whole picture for time `t`, every
frame, with Parts and Beams. Because of that you can run it here, look at the
frames, and fix what you see. **Looking is the job**: never deliver an effect whose
frames you have not viewed.

`vfx.py` below means `scripts/vfx.py` in this skill's folder. Needs Python 3.9+,
Node and ffmpeg; run `python vfx.py setup` once per machine to fetch the rest.
Run commands from the user's project; effects live in `vfx/Effects/`.

## Workflow

### 1. Understand the wish

If there is a clip: `python vfx.py study clip.mp4`, view every sheet, then zoom in
with `--from 1.2 --to 1.8` around the hit. Write down what makes it good: the
timing, how colours are split, the main shape. A reference shows the wanted
*quality and style*. Design something new for the user's game unless they ask for
that same effect, and never copy its characters or logos.

Ask at most three questions, in one go, each with a recommended answer, and only
if the answer is missing:
- What does it do in the game (who casts, what is hit, how far, how often)?
- Element, mood and colours? Does the game already have a style?
- Quick move (0.4-1 s), ability (1-2 s) or ultimate (2.5-4 s)?

If they said "just make it", choose and say what you chose.

### 2. Write the plan (short, in chat)

- **Idea** in one sentence, with one thing people will remember (a dragon bites
  the sun, not "fire explosion").
- **Beat sheet**: time, what is seen, size 1-10. One beat is the biggest.
- **Palette**: near-white hot, main, second, dark. Name the job of each.
- **Layers**: main shape, support, ground contact, small bits.
- **Feel**: which moment gets the shake, hold or flash, and the cue names for damage and sound.

Read `references/design.md` before planning and `references/canvas.md` before coding.

### 3. Build

    python vfx.py new FrostNova

This writes a small working effect with the usual beats. Replace its content with
your plan. Open one or two files in `examples/` that share a technique, for the
technique and not to copy the look (the list is at the end of `canvas.md`).
Look through "Ready-made shapes" in `canvas.md` before drawing something by hand.
Build main shape and timing first, view it, then add the rest.

### 4. Look, judge, fix

    python vfx.py sheet FrostNova                       # the whole effect
    python vfx.py sheet FrostNova --from 0.3 --to 0.7   # every frame of the hit
    python vfx.py sheet FrostNova --view behind         # also: side, top
    python vfx.py sheet FrostNova --bright              # in a daylight map
    python vfx.py sheet FrostNova --options '{"Detail": 0.4}'   # what a phone shows

View the sheet and answer honestly:
1. Small and blurred, can you still tell what it is?
2. Is one moment clearly the biggest, with a build-up before it?
3. Are there light, middle and dark areas, or is it one bright blob?
4. Does anything pop in, vanish, hang still, or show a hard edge or a cut-off end?
5. Does it touch the ground and light it?
6. Does it hold up from the angle players really have (usually `behind`), on a bright map,
   and at low detail?
7. Next to the reference or the plan, what is weakest? Fix that first.

Fix and look again. Expect at least three rounds; stop when an extra round no
longer finds something you would be embarrassed by. Answer every `CHECK` line the
tool prints. The symptom table in `design.md` says what to change.

### 5. Deliver

    python vfx.py video FrostNova
    python vfx.py build

Hand over `preview/FrostNova.mp4`, `VFXEngine.rbxm` (drag into ReplicatedStorage)
and `VFXEngine.rbxl` (demo place: open, press Play). Give the few lines that fire
it in *their* game, from "Use in a game" in `canvas.md`. Say that the preview is
drawn outside Roblox, so glow and brightness differ a little in Studio, and do not
claim it was tested in Studio unless it was. If you can reach their Studio, play it
there and look. Then ask one concrete question ("is the hit big enough?").

If the project keeps notes, offer to save lasting taste (palette, style, scale) so
the next effects belong to the same family.
