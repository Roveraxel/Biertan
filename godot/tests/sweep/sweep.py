#!/usr/bin/env python3
"""Visual sweep of every level (audit 2026-12-17).

  python3 tests/sweep/sweep.py OUTDIR [level ...]        (needs the web build served on :8765)

Per level: <id>_spawn.png and <id>_target.png (where the quest pointer leads), game time frozen; <id>_*.log holds the
console. report.txt lists console errors per level; contact.png puts every spawn shot on one sheet.
Flicker is NOT measured: the software renderer here does not reproduce the z-fighting of a real GPU (tried 2026-12-17,
old and new builds scored the same). Flat-layer flicker is prevented by Fx.GROUND_LAYERS, checked by tests/validate.gd.
"""
import json, os, re, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = "/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64"
ALL = ["stana", "hillchurch", "forest", "road_stretch", "sighisoara", "cellar", "viscri", "viscri_church", "crit", "crit_church",
       "critforest", "saschiz", "saschiz_church", "uriasi", "sapartoc", "apold", "apold_church", "cris", "crisforest", "malancrav",
       "malcrypt", "richisvillage", "richisforest", "ieleridge", "vineyard", "gorge", "tunnel", "crypt", "draculhouse",
       "biertanfort", "sacristy"]

def places(ids):
    """spawn and quest target of each level, from a headless build"""
    out = subprocess.run([GODOT, "--headless", "-s", "tests/load.gd", "--"] + ids, cwd=ROOT, capture_output=True, text=True, timeout=1500).stdout
    res = {}
    for line in out.splitlines():
        m = re.match(r"([a-z_]+): \d+ ms .*spawn=\(([-\d.]+), ([-\d.]+)\).*target=(.*)$", line)
        if not m: continue
        t = re.match(r"\[\(([-\d.]+), ([-\d.]+)\)", m.group(4))
        res[m.group(1)] = ((float(m.group(2)), float(m.group(3))), (float(t.group(1)), float(t.group(2))) if t else None)
    return res


def main():
    out = os.path.abspath(sys.argv[1])
    ids = sys.argv[2:] or ALL
    os.makedirs(out, exist_ok=True)
    pl = places(ids)
    jobs = []
    for i in ids:
        if i not in pl:
            print("NO PLACE", i); continue
        (sx, sy), tg = pl[i]
        jobs.append({"name": f"{i}_spawn", "q": f"level={i}&at={sx:.0f},{sy:.0f}"})
        if tg: jobs.append({"name": f"{i}_target", "q": f"level={i}&at={tg[0]:.0f},{tg[1] + 90:.0f}"})
    jf = os.path.join(out, "jobs.json")
    json.dump(jobs, open(jf, "w"))
    subprocess.run(["node", os.path.join(ROOT, "tests/sweep/shot.js"), jf, out], timeout=7200)
    lines = []
    for i in ids:
        for kind in ("spawn", "target"):
            log = f"{out}/{i}_{kind}.log"
            if not os.path.exists(log):
                if kind == "spawn": lines.append(f"{i:16s} NO SHOT")
                continue
            errs = [l for l in open(log) if "ERROR" in l or "PAGEERROR" in l or "SWEEP FAIL" in l]
            lines.append(f"{i:16s} {kind:6s} " + (f"{len(errs)} errors, first: {errs[0].strip()[:110]}" if errs else "ok"))
    open(f"{out}/report.txt", "w").write("\n".join(lines) + "\n")
    print("\n".join(lines))
    shots = [f"{out}/{i}_spawn.png" for i in ids if os.path.exists(f"{out}/{i}_spawn.png")]
    if shots:
        cols, tw, th = 6, 320, 200
        rows = (len(shots) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * tw, rows * (th + 18)), (20, 20, 20))
        d = ImageDraw.Draw(sheet)
        for n, p in enumerate(shots):
            x, y = (n % cols) * tw, (n // cols) * (th + 18)
            sheet.paste(Image.open(p).convert("RGB").resize((tw, th)), (x, y + 18))
            d.text((x + 4, y + 3), os.path.basename(p).replace("_spawn.png", ""), fill=(255, 200, 80))
        sheet.save(f"{out}/contact.png")

if __name__ == "__main__":
    main()
