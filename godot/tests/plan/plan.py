#!/usr/bin/env python3
"""python3 tests/plan/plan.py <level> <out.png> : top-down plan of a built level (roads, houses with their fronts,
walls, trees, props). Houses are drawn rotated; the thick edge is the front (toward the street)."""
import json, math, subprocess, sys, os
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
lvl, out = sys.argv[1], sys.argv[2]
js = "/tmp/plan_%s.json" % lvl
subprocess.run(["/home/claude/gd/Godot_v4.7.2-stable_linux.x86_64", "--headless", "-s", "tests/plan/dump.gd", "--", lvl, js], cwd=ROOT, capture_output=True, timeout=600)
d = json.load(open(js))
W, H = d["size"]; k = 1400.0 / max(W, H)
im = Image.new("RGB", (int(W * k) + 1, int(H * k) + 1), (44, 54, 38)); dr = ImageDraw.Draw(im)
P = lambda p: (p[0] * k, p[1] * k)
for t in d["trees"]: x, y = P(t); dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(30, 80, 40))
for r in d["roads"]: dr.line([P(p) for p in r["pts"]], fill=(150, 150, 160) if r["w"] >= 120 else (150, 120, 80), width=max(1, int(r["w"] * k)))
for c in d["curtains"]: dr.line([P(p) for p in c], fill=(230, 230, 230), width=3)
for b in d["blocks"]:
    a = math.radians(b["angle"]); up = (-math.sin(a), -math.cos(a)); rt = (math.cos(a), -math.sin(a))
    w, h = b["size"]; c = b["c"]
    # b.c is the front edge centre; the house extends `up` by its depth
    f0 = (c[0] - rt[0] * w / 2, c[1] - rt[1] * w / 2); f1 = (c[0] + rt[0] * w / 2, c[1] + rt[1] * w / 2)
    b1 = (f1[0] + up[0] * h, f1[1] + up[1] * h); b0 = (f0[0] + up[0] * h, f0[1] + up[1] * h)
    col = {"house": (200, 90, 70), "church": (240, 240, 240), "tower": (200, 200, 200)}.get(b["style"], (120, 120, 120))
    dr.polygon([P(f0), P(f1), P(b1), P(b0)], fill=col, outline=(20, 20, 20))
    dr.line([P(f0), P(f1)], fill=(255, 230, 120), width=2)
for p in d["props"]:
    x, y = P(p["p"]); col = (80, 160, 255) if p["kind"] == "npc" else (255, 200, 60)
    dr.ellipse([x - 3, y - 3, x + 3, y + 3], fill=col)
x, y = P(d["spawn"]); dr.rectangle([x - 5, y - 5, x + 5, y + 5], outline=(255, 0, 255), width=2)
im.save(out); print(out, im.size)
