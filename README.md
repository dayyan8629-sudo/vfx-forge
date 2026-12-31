# VFX Forge

A Claude skill that designs original Roblox VFX. Describe an effect, or send a clip of one you like, and
Claude plans it, codes it, looks at every frame and hands you a file for your game.
Effects are pure code (Parts and Beams): no textures, meshes or uploads.

![Example effects](demo/examples.jpg)

Videos: [seven examples](demo/examples.mp4) and [StormStrike](demo/StormStrike.mp4).
The previews are rendered outside Roblox, so glow and brightness differ a little in Studio.

## Install

**Claude Code**

    git clone https://github.com/dayyan8629-sudo/vfx-forge ~/.claude/skills/vfx-forge

**Claude app**: download this repository as a zip (Code > Download ZIP) and upload it as a skill.

Needs Python 3.9+, Node and ffmpeg. Claude runs `scripts/vfx.py setup` once to fetch the rest.

## Ask for an effect

- "Make a water slash for my katana."
- "I need an ice ultimate, about 3 seconds, blue and white."
- Send a clip: "I want a fire dash this good."

You get a preview video, `VFXEngine.rbxm` to drag into ReplicatedStorage, and `VFXEngine.rbxl`, a demo
place to open in Studio.

## Play one in your game

```lua
-- LocalScript
local VFX = require(game.ReplicatedStorage.VFXEngine)
VFX.Play("StormStrike", CFrame.new(0, 0, 0), { Scale = 1 })
```

## Without Claude

    python scripts/vfx.py setup
    python scripts/vfx.py new FrostNova     # writes vfx/Effects/FrostNova.luau
    python scripts/vfx.py sheet FrostNova   # pictures of the whole effect
    python scripts/vfx.py video FrostNova
    python scripts/vfx.py build             # .rbxm and .rbxl

The drawing calls are in [`references/canvas.md`](references/canvas.md), tips on timing, shape and colour
in [`references/design.md`](references/design.md), and finished effects in [`examples/`](examples).
