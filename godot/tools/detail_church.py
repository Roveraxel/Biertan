# Adds architectural detail to a church model: pointed windows with stone surrounds along the nave walls, belfry
# openings with louvres, clock faces and a stone portal with plank doors on the tower. The extra parts are named
# stone_* / beam_* / wood_* so ModelKit draws them in dressed stone, dark glazing and light timber.
# Usage: python3 tools/detail_church.py models/<name>.glb out.glb   (run once on the ORIGINAL model; keep originals in models/orig/)
import bpy, bmesh, sys, math
from mathutils import Vector

src, out = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
church = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
dg = bpy.context.evaluated_depsgraph_get()
sc = bpy.context.scene

def cast(o, d):
    r = sc.ray_cast(dg, Vector(o), Vector(d))
    return (r[1], r[2]) if r[0] else (None, None)

# tower = the highest point of the model
best = (-9, 0, 0)
for i in range(-45, 46):
    for j in range(-25, 26):
        x, y = i * 0.01, j * 0.01
        p, _ = cast((x, y, 1.0), (0, 0, -1))
        if p is not None and p.z > best[0]: best = (p.z, x, y)
tz, tx, ty = best
print("tower apex", best)

bufs = {"stone": [], "beam": [], "wood": []}   # (verts, faces) per kind

def add_box(kind, c, sx, sy, sz, yaw):
    """A box centred at c, local axes (x across the wall, y out of the wall, z up), turned by yaw."""
    vs = []
    for ix in (-1, 1):
        for iy in (-1, 1):
            for iz in (-1, 1):
                v = Vector((ix * sx / 2, iy * sy / 2, iz * sz / 2))
                v.rotate(__import__("mathutils").Euler((0, 0, yaw)))
                vs.append(c + v)
    buf = bufs[kind]; base = sum(len(b[0]) for b in [buf]) if False else len(buf[0]) if buf else 0
    buf.append((vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]))

def add_cyl(kind, c, r, depth, yaw, n=12, half=False):
    """A disc facing out of the wall (axis along local y)."""
    vs = []
    for k in range(2):
        for a in range(n):
            t = math.pi * a / (n - 1) if half else 2 * math.pi * a / n
            v = Vector((math.cos(t) * r, (k - 0.5) * depth, math.sin(t) * r))
            v.rotate(__import__("mathutils").Euler((0, 0, yaw)))
            vs.append(c + v)
    faces = []
    for a in range(n - 1 if half else n):
        b = (a + 1) % n
        faces.append((a, b, n + b, n + a))
    faces.append(tuple(range(n))); faces.append(tuple(reversed(range(n, 2 * n))))
    bufs[kind].append((vs, faces))

def pointed_window(c, yaw, w, h, louvre=False, depth=0.006):
    """c is the wall point at the window's foot centre; yaw turns the local +y onto the wall normal."""
    up = Vector((0, 0, 1)); n = Vector((-math.sin(yaw), math.cos(yaw), 0))
    base = c + n * depth * 0.5
    # stone surround (slightly larger), then the dark glazing, then a mullion
    add_box("stone", base + up * (h * 0.36), w + 0.012, depth, h * 0.72 + 0.008, yaw)
    add_box("beam", base + n * depth * 0.4 + up * (h * 0.36), w, depth, h * 0.72, yaw)
    # pointed head: two stone arcs approximated by a stepped wedge
    for k, f in enumerate((1.0, 0.72, 0.42)):
        add_box("stone", base + up * (h * 0.72 + k * h * 0.07 + h * 0.02), (w + 0.012) * f, depth, h * 0.075, yaw)
    add_box("beam", base + n * depth * 0.4 + up * (h * 0.76), w * 0.7, depth, h * 0.06, yaw)
    if louvre:
        for k in range(5):
            add_box("wood", base + n * depth * 0.9 + up * (h * 0.1 + k * h * 0.13), w * 0.9, depth * 0.6, h * 0.045, yaw)
    else:
        add_box("stone", base + n * depth * 0.8 + up * (h * 0.36), w * 0.07, depth * 0.6, h * 0.72, yaw)   # mullion
        add_box("stone", base + n * depth * 0.8 + up * (h * 0.5), w * 0.9, depth * 0.6, h * 0.04, yaw)       # transom

def clock(c, yaw, r):
    n = Vector((-math.sin(yaw), math.cos(yaw), 0)); up = Vector((0, 0, 1)); right = Vector((math.cos(yaw), math.sin(yaw), 0))
    add_cyl("stone", c + n * 0.003, r * 1.15, 0.006, yaw)
    add_cyl("beam", c + n * 0.006, r, 0.006, yaw)
    add_box("stone", c + n * 0.009 + up * (r * 0.3), 0.012, 0.004, r * 0.6, yaw)
    add_box("stone", c + n * 0.009 + right * (r * 0.25), r * 0.5, 0.004, 0.012, yaw)

def flat_wall(p, nrm, axis_vec, tol=0.97):
    return nrm is not None and nrm.dot(axis_vec) > tol

dirs = [(0, -1, 0), (0, 1, 0), (-1, 0, 0), (1, 0, 0)]   # outward normals we try on the tower

# ---- the tower: belfry louvre windows, clock faces and a portal, on every free side
for d in dirs:
    dv = Vector(d); yaw = math.atan2(-d[0], d[1]) if d[1] != 0 or d[0] != 0 else 0.0
    yaw = math.atan2(-dv.x, dv.y)
    # ray from outside toward the tower axis
    for zz, kind in ((tz * 0.18, "belfry"), (-0.06, "clock"), (-0.40, "portal")):
        o = Vector((tx, ty, zz)) - dv * 0.9
        p, nrm = cast(o, dv)
        if p is None or not flat_wall(p, nrm, -dv): continue
        # the face must stay flat across the window width
        side = Vector((dv.y, -dv.x, 0)) * 0.03
        ok = True
        for s in (-1, 1):
            q, qn = cast(o + side * s, dv)
            if q is None or (q - p).dot(dv) > 0.006 or (q - p).dot(dv) < -0.006: ok = False
        if not ok: continue
        if kind == "belfry": pointed_window(p - Vector((0, 0, 0.045)), yaw, 0.05, 0.11, louvre=True)
        elif kind == "clock" and d[1] == -1 or kind == "clock" and d[0] == 1: clock(p + Vector((0, 0, 0)), yaw, 0.032)
        elif kind == "portal" and d[1] == -1:
            n = Vector((-math.sin(yaw), math.cos(yaw), 0)); up = Vector((0, 0, 1))
            base = Vector((p.x, p.y, p.z - 0.04))
            add_box("stone", base + n * 0.004 + up * 0.05, 0.085, 0.012, 0.10, yaw)
            add_box("wood", base + n * 0.010 + up * 0.04, 0.05, 0.008, 0.08, yaw)
            add_box("stone", base + n * 0.011 + up * 0.09, 0.05, 0.008, 0.014, yaw)

# ---- the nave and chancel: tall pointed windows between the buttresses, on both long walls
def tower_dist(x, y): return math.hypot(x - tx, y - ty)
for side in (-1, 1):
    d = Vector((0, side, 0)); yaw = math.atan2(-d.x, d.y)
    for i in range(-40, 41, 1):
        x = i * 0.0125
        if abs(x - tx) < 0.085: continue
        for zc in (-0.40, -0.35):
            pass
        z_foot = -0.40
        o = Vector((x, -side * 1.0, z_foot)) * 1.0
        o = Vector((x, -side * 0.9, z_foot))
        p, nrm = cast(o, d)
        if p is None or not flat_wall(p, nrm, -d, 0.985): continue
        # flat across the window width and tall enough: the wall must stay at this depth up the window height
        ok = True
        for dz in (0.0, 0.05, 0.10):
            for dx in (-0.016, 0.016):
                q, qn = cast(Vector((x + dx, -side * 0.9, z_foot + dz)), d)
                if q is None or abs(q.y - p.y) > 0.004 or not flat_wall(q, qn, -d, 0.985): ok = False
        if not ok: continue
        # keep windows apart
        if any(abs(x - px) < 0.075 for (px, ps) in globals().setdefault("placed", []) if ps == side): continue
        placed.append((x, side))
        pointed_window(Vector((p.x, p.y, z_foot)), yaw, 0.026, 0.11)

# ---- build the objects
for kind, parts in bufs.items():
    if not parts: continue
    bm = bmesh.new()
    for vs, faces in parts:
        bv = [bm.verts.new(v) for v in vs]
        for f in faces:
            try: bm.faces.new([bv[i] for i in f])
            except ValueError: pass
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(kind + "_det"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(kind + "_detail", me); sc.collection.objects.link(o)
    m = bpy.data.materials.new(kind); m.use_nodes = True
    col = {"stone": (0.7, 0.68, 0.64, 1), "beam": (0.07, 0.07, 0.09, 1), "wood": (0.5, 0.36, 0.22, 1)}[kind]
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = col
    o.data.materials.append(m)
    print(kind, len(parts), "parts")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
print("wrote", out)
