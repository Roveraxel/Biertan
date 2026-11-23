# Builds the Saxon / Transylvanian village houses in Blender and exports a GLB (tools/render_iso.py turns it into the game sprite).
# Usage: python3 tools/make_saxon_house.py out.glb <variant>
#   0 saxon (tall street-gable, stepped gable, arched gate)   1 v1 (long cream house, dormers)   2 v2 (half-timbered upper floor)
#   3 v3 (low ochre cottage)   4 v5 (two-storey townhouse)   5 v6 (tall rose gable)   6 big (farmhouse, hay loft)   7 barn
import bpy, bmesh, sys, math, os, random
from mathutils import Vector
from PIL import Image

out = sys.argv[-2]
V = int(sys.argv[-1])
random.seed(11 + V)
bpy.ops.wm.read_factory_settings(use_empty=True)
col = bpy.context.scene.collection
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
TMP = "/tmp/saxon_tex"; os.makedirs(TMP, exist_ok=True)
SCALE = {}

def mat(name, rgb, rough=0.9, tex=None, tile=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]; bsdf.inputs["Roughness"].default_value = rough
    if tex:
        im = Image.open(os.path.join(TEX, tex + "_diff_1k.png")).convert("RGB")
        px = im.load(); w, h = im.size
        lum = [0.299 * px[x, y][0] + 0.587 * px[x, y][1] + 0.114 * px[x, y][2] for y in range(h) for x in range(w)]
        avg = sum(lum) / len(lum)
        o = Image.new("RGB", im.size); op = o.load()
        for y in range(h):
            for x in range(w):
                l = lum[y * w + x] / avg
                op[x, y] = tuple(int(min(255, max(0, c * 255 * (0.55 + 0.45 * l)))) for c in rgb)
        path = os.path.join(TMP, "%d_%s.png" % (V, name)); o.save(path)
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(path); tn.interpolation = "Closest"
        nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"]); SCALE[name] = tile
    else:
        bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    return m

# per-variant colours: wall plaster, accent (trim / shutters), roof tile
PAL = [
    ((0.93, 0.88, 0.76), (0.28, 0.42, 0.36), (0.62, 0.3, 0.2)),
    ((0.95, 0.93, 0.86), (0.46, 0.3, 0.2), (0.58, 0.28, 0.2)),
    ((0.9, 0.84, 0.72), (0.3, 0.2, 0.14), (0.6, 0.27, 0.19)),
    ((0.88, 0.68, 0.4), (0.3, 0.38, 0.3), (0.55, 0.3, 0.22)),
    ((0.66, 0.78, 0.68), (0.95, 0.93, 0.86), (0.6, 0.28, 0.2)),
    ((0.9, 0.66, 0.6), (0.4, 0.27, 0.2), (0.6, 0.3, 0.2)),
    ((0.94, 0.9, 0.8), (0.34, 0.24, 0.17), (0.55, 0.26, 0.19)),
    ((0.5, 0.38, 0.26), (0.3, 0.22, 0.15), (0.4, 0.32, 0.26)),
][V]
M = {
    "wall": mat("wall", PAL[0], 0.95, "px_plaster0", 2.0),
    "wall2": mat("wall2", tuple(c * 0.9 for c in PAL[0]), 0.95, "px_plaster3", 1.6),
    "trim": mat("trim", PAL[1], 0.7),
    "roof": mat("roof", PAL[2], 0.9, "px_roof" if V != 7 else "px_shingle", 1.2),
    "roof2": mat("roof2", tuple(c * 0.8 for c in PAL[2]), 0.9, "px_roof" if V != 7 else "px_shingle", 1.2),
    "stone": mat("stone", (0.62, 0.6, 0.56), 0.95, "px_stone", 1.2),
    "wood": mat("wood", (0.5, 0.36, 0.24), 0.8, "px_planks", 1.0),
    "wood_d": mat("wood_d", (0.3, 0.21, 0.14), 0.8, "px_planks", 1.0),
    "beam": mat("beam", (0.24, 0.17, 0.12), 0.8, "px_planks", 1.0),
    "glass": mat("glass", (0.1, 0.13, 0.16), 0.3),
    "light": mat("light", (0.95, 0.75, 0.35), 0.5),
    "pot": mat("pot", (0.62, 0.32, 0.18), 0.8),
    "flower": mat("flower", (0.85, 0.2, 0.25), 0.8),
    "leaf": mat("leaf", (0.2, 0.38, 0.15), 0.8),
    "iron": mat("iron", (0.12, 0.12, 0.13), 0.6),
    "hay": mat("hay", (0.78, 0.65, 0.3), 0.95),
}

def box(name, c, s, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = s; o.data.materials.append(M[m]); return o

def cyl(name, c, r, h, m, verts=10, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=c, rotation=rot)
    o = bpy.context.object; o.name = name; o.data.materials.append(M[m]); return o

def sphere(name, c, r, m, sc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=r, location=c)
    o = bpy.context.object; o.name = name; o.scale = sc; o.data.materials.append(M[m]); return o

def mesh(name, verts, faces, m):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in verts]
    for f in faces:
        try: bm.faces.new([vs[i] for i in f])
        except ValueError: bm.faces.new([bm.verts.new(verts[i]) for i in f])
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(name, me); col.objects.link(o); o.data.materials.append(M[m]); return o

# ---------------------------------------------------------------- parts (front faces -Y, toward the camera)
def gable_roof(x0, x1, y0, y1, ze, rise, ridge_x=True, ov=0.5):
    """Gable roof. ridge_x: ridge runs along x (eaves front and back); else along y (a street gable)."""
    if ridge_x:
        yo0, yo1 = y0 - ov, y1 + ov; xo0, xo1 = x0 - ov * 0.5, x1 + ov * 0.5; ym = (y0 + y1) / 2
        v = [(xo0, yo0, ze), (xo1, yo0, ze), (xo1, yo1, ze), (xo0, yo1, ze), (xo0, ym, ze + rise), (xo1, ym, ze + rise)]
        mesh("roof_f", v, [(0, 1, 5, 4)], "roof"); mesh("roof_b", v, [(2, 3, 4, 5)], "roof2")
        for xe in (x0, x1):   # plaster gable triangles on the end walls
            mesh("gable", [(xe, y0, ze), (xe, y1, ze), (xe, ym, ze + rise * (y1 - y0) / (yo1 - yo0) * 1.0)], [(0, 1, 2), (2, 1, 0)], "wall")
        # barge boards
        box("ridge", ((xo0 + xo1) / 2, ym, ze + rise + 0.06), (xo1 - xo0 + 0.1, 0.3, 0.16), "roof2")
    else:
        xo0, xo1 = x0 - ov * 0.5, x1 + ov * 0.5; yo0, yo1 = y0 - ov, y1 + ov; xm = (x0 + x1) / 2
        v = [(xo0, yo0, ze), (xo0, yo1, ze), (xo1, yo1, ze), (xo1, yo0, ze), (xm, yo0, ze + rise), (xm, yo1, ze + rise)]
        mesh("roof_l", v, [(0, 4, 5, 1)], "roof"); mesh("roof_r", v, [(3, 2, 5, 4)], "roof2")
        box("ridge", (xm, (yo0 + yo1) / 2, ze + rise + 0.06), (0.3, yo1 - yo0 + 0.1, 0.16), "roof2")

def front_gable_face(x0, x1, y, ze, rise, m="wall"):
    mesh("gface", [(x0, y, ze), (x1, y, ze), ((x0 + x1) / 2, y, ze + rise)], [(0, 1, 2), (2, 1, 0)], m)

def hip_roof(x0, x1, y0, y1, ze, rise, ridge_in, ov=0.55):
    xo0, xo1, yo0, yo1 = x0 - ov, x1 + ov, y0 - ov, y1 + ov
    ym = (yo0 + yo1) / 2
    v = [(xo0, yo0, ze), (xo1, yo0, ze), (xo1, yo1, ze), (xo0, yo1, ze), (xo0 + ridge_in, ym, ze + rise), (xo1 - ridge_in, ym, ze + rise)]
    mesh("hip_f", v, [(0, 1, 5, 4)], "roof"); mesh("hip_b", v, [(2, 3, 4, 5)], "roof2")
    mesh("hip_l", v, [(3, 0, 4)], "roof2"); mesh("hip_r", v, [(1, 2, 5)], "roof2")

def window(x, z, y=0.0, w=0.8, h=1.1, shutters=True, flowers=False, side=0):
    """A front window (side=0) or a side window (side=+-1) at wall plane y (front) / x=y (side)."""
    if side == 0:
        box("wfr", (x, y - 0.04, z), (w + 0.18, 0.08, h + 0.18), "trim")
        box("wgl", (x, y - 0.08, z), (w, 0.03, h), "glass")
        box("wm1", (x, y - 0.1, z), (0.05, 0.03, h), "trim"); box("wm2", (x, y - 0.1, z), (w, 0.03, 0.05), "trim")
        box("sill", (x, y - 0.14, z - h / 2 - 0.1), (w + 0.34, 0.2, 0.07), "stone")
        box("lintel", (x, y - 0.08, z + h / 2 + 0.12), (w + 0.3, 0.12, 0.1), "stone")
        if shutters:
            for sx in (-1, 1): box("shut", (x + sx * (w / 2 + 0.3), y - 0.07, z), (w * 0.46, 0.05, h + 0.1), "trim")
        if flowers:
            box("fbox", (x, y - 0.24, z - h / 2 - 0.2), (w + 0.1, 0.2, 0.18), "wood_d")
            for k in range(3): sphere("fl", (x - w / 3 + k * w / 3, y - 0.26, z - h / 2 - 0.08), 0.1, "flower" if k % 2 == 0 else "leaf")
    else:
        s = side
        box("wfr", (y + s * 0.04, x, z), (0.08, w + 0.18, h + 0.18), "trim")
        box("wgl", (y + s * 0.08, x, z), (0.03, w, h), "glass")

def door(x, y=0.0, w=1.0, h=2.0, arch=False):
    box("dfr", (x, y - 0.06, h / 2 + 0.05), (w + 0.4, 0.14, h + 0.12), "stone")
    box("door", (x, y - 0.12, h / 2), (w, 0.06, h), "wood")
    for k in range(4): box("pl", (x - w * 0.36 + k * w * 0.24, y - 0.16, h / 2), (0.025, 0.02, h - 0.1), "wood_d")
    box("hinge", (x - w * 0.3, y - 0.16, h * 0.75), (w * 0.34, 0.03, 0.05), "iron"); box("hinge", (x - w * 0.3, y - 0.16, h * 0.25), (w * 0.34, 0.03, 0.05), "iron")
    box("step", (x, y - 0.4, 0.09), (w + 0.5, 0.5, 0.18), "stone")
    if arch:
        cyl("archtop", (x, y - 0.1, h), w / 2, 0.06, "wood", 14, (math.radians(90), 0, 0))

def arch_gate(x, y=0.0, w=2.2, h=2.5):
    """The big Saxon gate arch beside a street house: stone surround and a pair of plank leaves."""
    box("gpier", (x - w / 2 - 0.2, y - 0.1, h / 2), (0.4, 0.3, h), "stone"); box("gpier", (x + w / 2 + 0.2, y - 0.1, h / 2), (0.4, 0.3, h), "stone")
    cyl("garch", (x, y - 0.1, h), w / 2 + 0.4, 0.3, "stone", 18, (math.radians(90), 0, 0))
    cyl("gleaf", (x, y - 0.18, h), w / 2, 0.06, "wood", 18, (math.radians(90), 0, 0))
    box("gleaf", (x, y - 0.18, h / 2), (w, 0.06, h), "wood")
    for k in range(5): box("gpl", (x - w * 0.4 + k * w * 0.2, y - 0.22, h / 2), (0.03, 0.02, h), "wood_d")
    box("gband", (x, y - 0.2, h * 0.6), (w, 0.03, 0.08), "iron")

def chimney(x, y, z0, z1, w=0.8):
    box("chim", (x, y, (z0 + z1) / 2), (w, w, z1 - z0), "stone")
    box("chimcap", (x, y, z1 + 0.08), (w + 0.2, w + 0.2, 0.16), "stone")
    cyl("pot", (x, y, z1 + 0.3), 0.14, 0.3, "pot")

def stepped_gable(x0, x1, y, z0, steps=5, st_h=0.55, st_w=0.42):
    """A Saxon stepped gable wall rising above the eave on the street front."""
    half = (x1 - x0) / 2; xm = (x0 + x1) / 2
    for k in range(steps):
        wk = (half - k * st_w) * 2
        if wk <= 0.4: break
        box("step", (xm, y, z0 + st_h * k + st_h / 2), (wk, 0.34, st_h), "wall")
        box("cap", (xm, y, z0 + st_h * (k + 1) + 0.03), (wk + 0.1, 0.4, 0.07), "stone")
    # little finial
    cyl("fin", (xm, y, z0 + st_h * steps + 0.25), 0.06, 0.5, "iron", 6)

def timber_front(x0, x1, y, z0, z1, rows=1, studs=7):
    """Half-timbering on the front: a rail at the foot and head, studs, and diagonal braces."""
    box("rail_lo", ((x0 + x1) / 2, y - 0.05, z0), (x1 - x0, 0.1, 0.16), "beam"); box("rail_hi", ((x0 + x1) / 2, y - 0.05, z1), (x1 - x0, 0.1, 0.16), "beam")
    for k in range(studs):
        x = x0 + (x1 - x0) * k / (studs - 1)
        box("stud", (x, y - 0.05, (z0 + z1) / 2), (0.15, 0.1, z1 - z0), "beam")
    for k in range(studs - 1):
        xa = x0 + (x1 - x0) * k / (studs - 1); xb = x0 + (x1 - x0) * (k + 1) / (studs - 1)
        ang = math.atan2(z1 - z0, xb - xa) * (1 if k % 2 == 0 else -1)
        box("brace", ((xa + xb) / 2, y - 0.06, (z0 + z1) / 2), (math.hypot(xb - xa, z1 - z0) * 0.98, 0.09, 0.12), "beam", (0, -ang, 0))

def dormer(x, ze, y, rise=1.0):
    """A small dormer window on the front roof slope (y = where the slope is at height ze)."""
    box("dwall", (x, y, ze + 0.5), (1.3, 0.5, 1.0), "wall")
    window(x, ze + 0.5, y - 0.25, 0.6, 0.6, shutters=False)
    mesh("droof", [(x - 0.85, y - 0.4, ze + 1.0), (x + 0.85, y - 0.4, ze + 1.0), (x + 0.85, y + 0.4, ze + 1.55), (x - 0.85, y + 0.4, ze + 1.55)], [(0, 1, 2, 3)], "roof")

def string_course(x0, x1, y0, y1, z, t=0.16):
    box("course_f", ((x0 + x1) / 2, y0 - 0.03, z), (x1 - x0 + 0.1, 0.08, t), "stone"); box("course_b", ((x0 + x1) / 2, y1 + 0.03, z), (x1 - x0 + 0.1, 0.08, t), "stone")
    for s in (x0, x1): box("course_s", (s + (-0.03 if s == x0 else 0.03), (y0 + y1) / 2, z), (0.08, y1 - y0 + 0.1, t), "stone")

def plinth(x0, x1, y0, y1, h=0.55):
    box("plinth", ((x0 + x1) / 2, (y0 + y1) / 2, h / 2), (x1 - x0 + 0.2, y1 - y0 + 0.2, h), "stone")

def eave_details(x0, x1, y, z):
    for i in range(int((x1 - x0) / 0.45)):
        box("raft", (x0 + 0.2 + i * 0.45, y - 0.5, z + 0.05), (0.09, 0.55, 0.09), "wood_d", (math.radians(-18), 0, 0))
    box("gutter", ((x0 + x1) / 2, y - 0.62, z - 0.02), (x1 - x0 + 0.5, 0.1, 0.1), "iron")

# ---------------------------------------------------------------- the houses
if V == 0:   # tall street-gable house with a stepped gable and an arched gate beside it
    W, D, H1, H2 = 5.2, 7.0, 3.0, 2.8
    plinth(-W / 2, W / 2, 0, D); box("walls", (0, D / 2, (H1 + H2) / 2 + 0.2), (W, D, H1 + H2), "wall")
    string_course(-W / 2, W / 2, 0, D, 3.25)
    door(-1.0, w=0.95, h=2.0); window(1.2, 1.6, w=0.8, h=1.0, flowers=True)
    window(-1.2, 4.6, w=0.85, h=1.2); window(1.2, 4.6, w=0.85, h=1.2)
    arch_gate(W / 2 + 1.5, w=2.0, h=2.5); box("gate_wall", (W / 2 + 1.5, D * 0.1, 1.5), (3.1, 0.4, 3.0), "wall")
    gable_roof(-W / 2, W / 2, 0, D, 6.0, 2.8, ridge_x=False)
    stepped_gable(-W / 2, W / 2, 0.1, 6.0, steps=5)
    chimney(-1.2, D * 0.65, 7.0, 9.0)
    window(0, 6.9, w=0.5, h=0.7, shutters=False)
    box("hay_beam", (0, -0.25, 5.9), (0.14, 0.5, 0.14), "wood_d")
elif V == 1:   # long cream house, side gable, two dormers
    W, D, H = 8.0, 4.4, 3.2
    plinth(-W / 2, W / 2, 0, D); box("walls", (0, D / 2, H / 2 + 0.2), (W, D, H), "wall")
    door(0.0, w=1.0, h=2.1, arch=True)
    for x in (-2.8, -1.5, 1.5, 2.8): window(x, 1.9, w=0.8, h=1.15, flowers=(x in (-1.5, 1.5)))
    gable_roof(-W / 2, W / 2, 0, D, H + 0.2, 2.6)
    dormer(-2.2, H + 0.2 + 0.4, 0.5); dormer(2.2, H + 0.2 + 0.4, 0.5)
    eave_details(-W / 2, W / 2, 0, H + 0.2); chimney(3.0, D * 0.55, H + 1.5, H + 3.6); chimney(-3.0, D * 0.55, H + 1.5, H + 3.4, 0.7)
    for sx in (-1, 1): window(D * 0.5, 1.9, y=sx * W / 2, side=sx, w=0.7, h=1.0)
elif V == 2:   # half-timbered upper floor over a plastered ground floor, gabled
    W, D, H1, H2 = 6.2, 5.0, 2.8, 2.5
    plinth(-W / 2, W / 2, 0, D); box("ground", (0, D / 2, H1 / 2 + 0.2), (W, D, H1), "wall")
    box("upper", (0, D / 2 - 0.15, H1 + H2 / 2 + 0.2), (W + 0.3, D + 0.3, H2), "wall2")   # jettied
    box("jetty", (0, -0.1, H1 + 0.2), (W + 0.4, 0.14, 0.28), "beam")
    timber_front(-W / 2 - 0.1, W / 2 + 0.1, -0.16, H1 + 0.4, H1 + H2 + 0.1, studs=8)
    door(1.4, w=1.0, h=2.1); window(-1.4, 1.7, w=0.9, h=1.1, flowers=True); window(-0.1, 1.7, w=0.7, h=1.1, shutters=False)
    window(-1.5, H1 + 1.5, y=-0.17, w=0.8, h=1.0); window(1.5, H1 + 1.5, y=-0.17, w=0.8, h=1.0)
    gable_roof(-W / 2 - 0.15, W / 2 + 0.15, -0.15, D + 0.15, H1 + H2 + 0.2, 2.7, ridge_x=False)
    front_gable_face(-W / 2 - 0.15, W / 2 + 0.15, -0.2, H1 + H2 + 0.2, 2.0, "wall2")
    timber_front(-W / 2 + 0.7, W / 2 - 0.7, -0.22, H1 + H2 + 0.3, H1 + H2 + 1.5, studs=4)
    chimney(1.6, D * 0.7, H1 + H2 + 1.2, H1 + H2 + 3.4)
elif V == 3:   # low ochre cottage with a hip roof and a bench by the door
    W, D, H = 7.0, 4.2, 2.6
    plinth(-W / 2, W / 2, 0, D, 0.45); box("walls", (0, D / 2, H / 2 + 0.2), (W, D, H), "wall")
    door(-1.5, w=0.95, h=1.95); window(0.2, 1.5, w=0.8, h=1.0, flowers=True); window(1.9, 1.5, w=0.8, h=1.0); window(-3.0, 1.5, w=0.7, h=0.9)
    hip_roof(-W / 2, W / 2, 0, D, H + 0.2, 2.4, 1.2)
    eave_details(-W / 2, W / 2, 0, H + 0.2); chimney(1.6, D * 0.5, H + 1.2, H + 3.0)
    box("bench", (0.3, -0.5, 0.45), (1.6, 0.35, 0.07), "wood"); box("bench_l", (-0.4, -0.5, 0.22), (0.07, 0.3, 0.4), "wood_d"); box("bench_l", (1.0, -0.5, 0.22), (0.07, 0.3, 0.4), "wood_d")
    for k in range(3):
        for j in range(3 - k): cyl("log", (W / 2 + 0.4, 0.6 + j * 0.26 + k * 0.13, 0.15 + k * 0.22), 0.1, 1.1, "wood", 8, (math.radians(90), 0, 0))
elif V == 4:   # two-storey townhouse, hip roof, balcony
    W, D, H1, H2 = 6.4, 5.0, 2.9, 2.7
    plinth(-W / 2, W / 2, 0, D); box("walls", (0, D / 2, (H1 + H2) / 2 + 0.2), (W, D, H1 + H2), "wall")
    string_course(-W / 2, W / 2, 0, D, 3.2)
    door(0.0, w=1.1, h=2.2, arch=True); window(-1.9, 1.7, w=0.9, h=1.2, flowers=True); window(1.9, 1.7, w=0.9, h=1.2, flowers=True)
    for x in (-2.0, 0.0, 2.0): window(x, 4.6, w=0.85, h=1.3)
    box("balcony", (0, -0.45, 3.35), (2.4, 0.9, 0.1), "wood"); box("balc_rail", (0, -0.88, 3.8), (2.4, 0.05, 0.08), "iron")
    for k in range(9): box("balc_bar", (-1.1 + k * 0.275, -0.88, 3.6), (0.03, 0.03, 0.55), "iron")
    hip_roof(-W / 2, W / 2, 0, D, H1 + H2 + 0.2, 2.6, 1.4)
    dormer(0, H1 + H2 + 0.5, 0.5); chimney(-2.0, D * 0.55, H1 + H2 + 1.4, H1 + H2 + 3.2)
    for sx in (-1, 1):
        for z in (1.7, 4.6): window(D * 0.5, z, y=sx * W / 2, side=sx, w=0.7, h=1.1)
elif V == 5:   # tall rose gable with a dormer and a flower-box window
    W, D, H1, H2 = 5.0, 6.4, 2.7, 2.5
    plinth(-W / 2, W / 2, 0, D); box("walls", (0, D / 2, (H1 + H2) / 2 + 0.2), (W, D, H1 + H2), "wall")
    string_course(-W / 2, W / 2, 0, D, 3.1)
    door(0.9, w=0.95, h=2.0, arch=True); window(-1.1, 1.6, w=0.9, h=1.1, flowers=True)
    window(-1.1, 4.3, w=0.8, h=1.2); window(1.1, 4.3, w=0.8, h=1.2)
    gable_roof(-W / 2, W / 2, 0, D, H1 + H2 + 0.2, 2.8, ridge_x=False)
    front_gable_face(-W / 2, W / 2, -0.05, H1 + H2 + 0.2, 2.0)
    window(0, H1 + H2 + 0.9, y=-0.05, w=0.6, h=0.8, shutters=False)
    box("pulley", (0, -0.35, H1 + H2 + 1.9), (0.1, 0.7, 0.1), "wood_d"); chimney(0.0, D * 0.7, H1 + H2 + 1.6, H1 + H2 + 3.3)
elif V == 6:   # big farmhouse: long gabled house, gate arch, hay-loft opening
    W, D, H = 10.0, 5.2, 3.2
    plinth(-W / 2, W / 2, 0, D); box("walls", (0, D / 2, H / 2 + 0.2), (W, D, H), "wall")
    arch_gate(-1.5, w=2.6, h=2.8); box("gate_pier", (-1.5, -0.05, 1.6), (3.5, 0.3, 3.2), "wall")
    door(2.0, w=1.0, h=2.1); window(3.4, 1.8, w=0.85, h=1.15, flowers=True); window(0.8, 1.8, w=0.7, h=1.0)
    window(-4.2, 1.8, w=0.8, h=1.1); window(4.3, 1.8, w=0.8, h=1.1)
    gable_roof(-W / 2, W / 2, 0, D, H + 0.2, 3.0)
    box("loft", (-1.5, -0.1, H + 0.9), (1.3, 0.1, 1.2), "wood_d"); box("loft_door", (-1.5, -0.18, H + 0.9), (1.1, 0.05, 1.0), "wood")
    box("hoist", (-1.5, -0.55, H + 1.75), (0.1, 1.0, 0.1), "wood_d")
    eave_details(-W / 2, W / 2, 0, H + 0.2); chimney(3.0, D * 0.55, H + 1.5, H + 3.8)
    for k in range(5): sphere("hay", (-1.5 + k * 0.1, -0.7, H + 1.4), 0.12, "hay")
elif V == 7:   # barn: timber walls, double doors, hay loft hatch, steep shingled roof
    W, D, H = 9.0, 6.0, 3.4
    plinth(-W / 2, W / 2, 0, D, 0.35); box("walls", (0, D / 2, H / 2 + 0.2), (W, D, H), "wall")
    for k in range(13): box("plank", (-W / 2 + 0.35 + k * 0.7, -0.03, H / 2 + 0.2), (0.62, 0.05, H), "wall" if k % 2 else "wall2")
    box("bdoor", (0, -0.12, 1.7), (3.6, 0.1, 3.0), "wood"); box("bdoor_f", (0, -0.1, 1.7), (3.9, 0.1, 3.3), "beam")
    for sx in (-1, 1):
        box("bcross", (sx * 0.9, -0.2, 1.7), (1.7, 0.05, 0.12), "beam", (0, math.radians(52) * sx, 0)); box("bcross", (sx * 0.9, -0.2, 1.7), (1.7, 0.05, 0.12), "beam", (0, -math.radians(52) * sx, 0))
    box("bbar", (0, -0.2, 1.7), (3.6, 0.06, 0.1), "iron")
    gable_roof(-W / 2, W / 2, 0, D, H + 0.2, 3.6)
    box("hatch", (2.6, -0.1, H + 0.2 + 1.2), (1.0, 0.08, 1.0), "wood_d")
    for k in range(7): sphere("hay", (-3.4 + k * 0.3, -0.35, 0.3), 0.3, "hay", (1, 0.7, 0.8))
    box("lean", (W / 2 + 1.2, D / 2, 1.2), (2.4, D * 0.8, 0.14), "wood", (0, math.radians(14), 0))

# world-scaled cube-projected UVs
for o in [o for o in col.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    mname = o.data.materials[0].name if o.data.materials else ""
    if mname not in SCALE: continue
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=SCALE[mname], scale_to_bounds=False, correct_aspect=False)
    bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
print("wrote", out)
