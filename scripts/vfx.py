#!/usr/bin/env python3
"""VFX Forge: study a reference, preview Roblox effects without Studio, and pack them.

  vfx.py setup                          fetch the tools once (Lune, three.js, a browser if needed)
  vfx.py study clip.mp4 [--from --to]   contact sheets of a reference video
  vfx.py new Name --dir vfx             start an effect from a small working template
  vfx.py sheet Name --dir vfx           run it, check it, draw a contact sheet  (--view, --from, --to)
  vfx.py video Name --dir vfx           30 fps preview video
  vfx.py build --dir vfx                VFXEngine.rbxm (for the game) and VFXEngine.rbxl (demo place)
"""
import argparse, json, os, platform, re, shutil, subprocess, sys, tarfile, urllib.request, zipfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
ENGINE = HERE.parent / "engine"
TOOLS = Path(os.environ.get("VFX_FORGE_HOME") or Path.home() / ".cache" / "vfx-forge")
LUNE, THREE = "0.9.4", "0.170.0"
EXE = ".exe" if os.name == "nt" else ""

TEMPLATE = '''-- One line: what the player sees and feels.
local U = require(script.Parent.Parent.Util)
local v3, hex = Vector3.new, U.hex

local HOT, MAIN, DARK = hex("F2FCFF"), hex("4FB8FF"), hex("1B2F7A")

return {
	Duration = 1.4,
	Cues = { Hit = 0.35 }, -- named moments, for damage and sound
	Hold = { { 0.38, 0.05 } }, -- hit-stop: at 0.38 s, freeze for 0.05 s
	-- only for the preview and the demo place
	Preview = { Eye = v3(0, 8, 26), Look = v3(0, 3.5, 0), Dummy = { v3(-6, 0, 0) } },
	Draw = function(c, t, o)
		local HIT = 0.35
		local a = t - HIT -- time since the hit

		-- 1. anticipation: something gathers and gets smaller
		local charge = U.window(t, 0, 0.28, 0.3, HIT)
		c:Sparkle(v3(0, 2, 0), 1.6 * charge, HOT)
		c:Ring(CFrame.new(0, 0.1, 0), 5 - 4 * U.ramp(t, 0, HIT), 0.15 * charge, MAIN)
		if a <= 0 then
			return
		end

		-- 2. impact: the brightest, biggest frame
		local flash = 1 - U.ramp(a, 0.03, 0.2)
		c:Glow(v3(0, 2, 0), 7 * flash, MAIN, flash)
		c:Light(v3(0, 4, 3), MAIN, 30, 4 * (1 - U.ramp(a, 0.05, 0.5)))
		c:Shake(0.6 * (1 - U.ramp(a, 0.03, 0.3)))

		-- 3. follow-through: shapes thrown out, fast then slow
		local fade = 1 - U.ramp(a, 0.25, 0.8)
		c:Ring(CFrame.new(0, 0.1, 0), 7 * U.burst(a, 0, 0.5), 0.5 * fade, HOT)
		for i = 1, c:Count(14) do
			local d = v3(U.range(i, 1, -1, 1), U.range(i, 2, 0.2, 1), U.range(i, 3, -1, 1)).Unit
			local p = v3(0, 2, 0) + d * U.burst(a, 0, 0.6) * U.range(i, 4, 3, 7)
			c:Line(p, p + d * 1.6 * fade, 0.35 * fade, 0, if i % 2 == 0 then HOT else MAIN)
		end

		-- 4. leftovers: small, dark, gone before Duration
		for i = 1, 10 do
			local gone = U.ramp(a, 0.45 + U.rnd(i, 5) * 0.2, 0.8 + U.rnd(i, 6) * 0.2)
			c:Smoke(U.polar(i * 2.4, 3.5 * U.burst(a, 0, 0.5), 0.6), 0.9 * U.pop(a, 0, 0.3), gone, DARK, MAIN)
		end
	end,
}
'''


def run(cmd, **kw):
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True, **kw)
    if r.returncode:
        text = (r.stderr or r.stdout).split("[Stack Begin]")[0].strip()
        sys.exit("FAILED: " + "\n".join(text.splitlines()[-15:]))
    return r.stdout


def lune():
    p = TOOLS / ("lune" + EXE)
    return p if p.exists() else sys.exit("Run `vfx.py setup` first.")


def node_env():
    return {**os.environ, "NODE_PATH": os.pathsep.join(filter(None, [os.environ.get("NODE_PATH"), str(TOOLS / "node_modules")]))}


def need(name):
    return shutil.which(name) or sys.exit(f"{name} is not installed.")


def setup(a):
    TOOLS.mkdir(parents=True, exist_ok=True)
    if not (TOOLS / ("lune" + EXE)).exists():
        system = {"Darwin": "macos", "Windows": "windows"}.get(platform.system(), "linux")
        arch = "aarch64" if platform.machine().lower() in ("arm64", "aarch64") else "x86_64"
        z = TOOLS / "lune.zip"
        urllib.request.urlretrieve(f"https://github.com/lune-org/lune/releases/download/v{LUNE}/lune-{LUNE}-{system}-{arch}.zip", z)
        with zipfile.ZipFile(z) as f:
            f.extract("lune" + EXE, TOOLS)
        z.unlink()
        lune().chmod(0o755)
    if not (TOOLS / "package/build/three.module.js").exists():
        t = TOOLS / "three.tgz"
        urllib.request.urlretrieve(f"https://registry.npmjs.org/three/-/three-{THREE}.tgz", t)
        with tarfile.open(t) as f:
            f.extractall(TOOLS, members=[m for m in f if m.isfile() and re.match(r"package/(build|examples/jsm)/", m.name) and ".." not in m.name])
        t.unlink()
    need("ffmpeg")
    probe = [need("node"), "-e", "require('playwright').chromium.launch().then(b=>b.close())"]
    if subprocess.run(probe, env=node_env(), capture_output=True).returncode:
        npm, npx = need("npm"), need("npx")
        run([npm, "install", "--prefix", TOOLS, "playwright"])
        run([npx, "--prefix", TOOLS, "playwright", "install", "chromium"], cwd=TOOLS)
        run(probe, env=node_env())
    print("ready:", TOOLS)


def study(a):
    out = Path(a.out or "vfx-study")
    out.mkdir(parents=True, exist_ok=True)
    for old in out.glob("study_*.jpg"):
        old.unlink()
    zoom = a.start is not None or a.end is not None
    cut = (["-ss", a.start] if a.start is not None else []) + (["-to", a.end] if a.end is not None else [])
    fps = a.fps or (15 if zoom else 5)
    label = f"drawtext=text='%{{pts\\:flt\\:{a.start or 0}}}':fontcolor=yellow:fontsize=22:x=6:y=6:box=1:boxcolor=black,"
    for text in (label, ""):  # some ffmpeg builds have no drawtext
        r = subprocess.run([need("ffmpeg"), "-v", "error", "-y", *map(str, cut), "-i", a.clip, "-vf",
                            f"fps={fps},scale='if(gt(iw,ih),420,300)':-2,{text}tile=5x5", str(out / "study_%02d.jpg")], capture_output=True, text=True)
        if r.returncode == 0:
            break
    else:
        sys.exit(r.stderr)
    print(f"{fps} frames a second, 25 to a sheet, left to right:")
    for f in sorted(out.glob("study_*.jpg")):
        print(" ", f)


def new(a):
    if not re.fullmatch(r"[A-Z][A-Za-z0-9]*", a.name):
        sys.exit("Use a name like FrostNova.")
    f = Path(a.dir) / "Effects" / f"{a.name}.luau"
    if f.exists():
        sys.exit(f"{f} already exists.")
    f.parent.mkdir(parents=True, exist_ok=True)
    f.write_text(TEMPLATE)
    print("wrote", f)


def simulate(a, fps=30):
    effects = Path(a.dir) / "Effects"
    if not effects.is_dir():
        effects = Path(a.dir)
    out = Path(a.dir) / "preview"
    if a.bright:
        a.options = json.dumps({**json.loads(a.options), "Bright": True})
    sim = out / "sim"
    shutil.rmtree(sim, ignore_errors=True)
    sim.mkdir(parents=True)
    run([lune(), "run", HERE / "simulate.luau", ENGINE.as_posix(), effects.resolve().as_posix(), sim.resolve().as_posix(), fps, a.name, a.options, a.view])
    report = json.loads((sim / "report.json").read_text())
    for name, r in report.items():
        print(f"{name}: {r['seconds']} s, up to {r['mostPieces']} pieces, reaches {r['reachSideways']:.0f} studs sideways and {r['reachUp']:.0f} up")
        counts = r["pieces"]
        notes = []
        if r["mostPieces"] > 500:
            notes.append("heavy: fine for one ultimate, too much for a move many players use (aim under 250)")
        size = r["sizes"]
        if size[-1] > 0.03 * max(size):
            notes.append(f"still {100 * size[-1] / max(size):.0f}% of its full size in the last frame: it will vanish abruptly")
        big = next((i for i, n in enumerate(size) if n > 0.6 * max(size)), 0)
        if big <= 1 and r["seconds"] > 0.5 and not r["loop"]:
            notes.append("full size in the first frames: is there any anticipation?")
        if r["leftBehind"]:
            notes.append("instances left in workspace")
        for n in notes:
            print("  CHECK:", n)
    return out, sim, list(report)


def frames(a, out, sim, names, w, h, step, view="play"):
    f = out / "frames"
    shutil.rmtree(f, ignore_errors=True)
    jobs = [subprocess.Popen([need("node"), str(HERE / "render.js"), str(sim), str(TOOLS / "package"), str(f), str(w), str(h), str(step), g, view],
                             env=node_env()) for g in filter(None, (",".join(names[i::3]) for i in range(3)))]
    if any([j.wait() for j in jobs]):
        sys.exit("render failed")
    return f


def sheet(a):
    out, sim, names = simulate(a)
    for name in names:
        p = sim / f"{name}.json"
        d = json.loads(p.read_text())
        lo, hi = int((a.start or 0) * 30), int((a.end or 1e4) * 30) + 1
        d["frames"] = d["frames"][lo:hi]
        n = len(d["frames"])
        step = max(1, -(-n // 20))
        d["frames"] = d["frames"][::step]
        p.write_text(json.dumps(d))
        print(f"  {name}: one picture every {step / 30:.3f} s from {lo / 30:.2f} s, 4 in a row")
    f = frames(a, out, sim, names, 640, 360, 1, a.view)
    for name in names:
        jpg = out / f"{name}_{a.view}.jpg"
        run([need("ffmpeg"), "-v", "error", "-y", "-i", f / name / "%04d.jpg", "-vf", "tile=4x5:padding=4", "-frames:v", "1", jpg])
        print(" ", jpg)
    shutil.rmtree(f); shutil.rmtree(sim)


def video(a):
    out, sim, names = simulate(a)
    f = frames(a, out, sim, names, 1280, 720, 1, a.view)
    for name in names:
        mp4 = out / f"{name}.mp4"
        run([need("ffmpeg"), "-v", "error", "-y", "-framerate", "30", "-i", f / name / "%04d.jpg", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "19", mp4])
        print(" ", mp4)
    shutil.rmtree(f); shutil.rmtree(sim)


def build(a):
    effects = Path(a.dir) / "Effects"
    out = Path(a.out or a.dir)
    out.mkdir(parents=True, exist_ok=True)
    print(run([lune(), "run", HERE / "build.luau", ENGINE.as_posix(), effects.resolve().as_posix(), out.resolve().as_posix()]).strip())
    print("wrote", out / "VFXEngine.rbxm", "and", out / "VFXEngine.rbxl")


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
sub = p.add_subparsers(dest="cmd", required=True)
sub.add_parser("setup").set_defaults(fn=setup)
s = sub.add_parser("study"); s.set_defaults(fn=study)
s.add_argument("clip"); s.add_argument("--fps", type=float)
s.add_argument("--out"); s.add_argument("--from", dest="start", type=float); s.add_argument("--to", dest="end", type=float)
s = sub.add_parser("new"); s.set_defaults(fn=new); s.add_argument("name"); s.add_argument("--dir", default="vfx")
for n, fn in (("sheet", sheet), ("video", video)):
    s = sub.add_parser(n); s.set_defaults(fn=fn)
    s.add_argument("name", nargs="?", default="*", help="Name, Name,Name or leave out for all")
    s.add_argument("--dir", default="vfx"); s.add_argument("--options", default="{}", help='JSON, e.g. {"Length": 30}')
    s.add_argument("--view", choices=["play", "side", "behind", "top"], default="play")
    s.add_argument("--from", dest="start", type=float); s.add_argument("--to", dest="end", type=float)
    s.add_argument("--bright", action="store_true", help="daylight map instead of a dark stage")
s = sub.add_parser("build"); s.set_defaults(fn=build); s.add_argument("--dir", default="vfx"); s.add_argument("--out")

if __name__ == "__main__":
    a = p.parse_args()
    a.fn(a)
