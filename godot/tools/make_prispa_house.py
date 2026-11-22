# Builds a Romanian village house with a prispă (open porch on carved posts) in Blender and exports a GLB.
# Usage: python3 tools/make_prispa_house.py out.glb [variant]   (variant 0: white & blue, 1: ochre, 2: blue walls)
import bpy, bmesh, sys, math, random
from mathutils import Vector

out = sys.argv[-2] if sys.argv[-1].isdigit() else sys.argv[-1]
variant = int(sys.argv[-1]) if sys.argv[-1].isdigit() else 0
random.seed(7 + variant)
bpy.ops.wm.read_factory_settings(use_empty=True)
col = bpy.context.scene.collection

import os
from PIL import Image
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures")
TMP = "/tmp/prispa_tex"; os.makedirs(TMP, exist_ok=True)
SCALE = {}   # material -> metres per texture tile (for the cube-projected UVs)

def mat(name, rgb, rough=0.85, tex=None, tile=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    if tex:
        # the game's own pixel texture, tinted toward the colour, so the house matches the world's materials
        im = Image.open(os.path.join(TEX, tex + "_diff_1k.png")).convert("RGB")
        px = im.load(); w, h = im.size
        lum = [0.299 * px[x, y][0] + 0.587 * px[x, y][1] + 0.114 * px[x, y][2] for y in range(h) for x in range(w)]
        avg = sum(lum) / len(lum)
        out_im = Image.new("RGB", im.size)
        op = out_im.load()
        for y in range(h):
            for x in range(w):
                l = lum[y * w + x] / avg
                op[x, y] = tuple(int(min(255, max(0, c * 255 * (0.55 + 0.45 * l)))) for c in rgb)
        path = os.path.join(TMP, name + ".png"); out_im.save(path)
        img = bpy.data.images.load(path)
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = img; tn.interpolation = "Closest"
        nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
        SCALE[name] = tile
    else:
        bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    return m

WALL = [(0.95, 0.93, 0.87), (0.86, 0.66, 0.38), (0.6, 0.72, 0.84)][variant]
BAND = [(0.24, 0.4, 0.64), (0.45, 0.3, 0.2), (0.22, 0.32, 0.56)][variant]
M = {
    "wall": mat("wall", WALL, 0.95, "px_plaster0", 2.0),
    "band": mat("band", BAND, 0.9, "px_plaster3", 1.5),
    "clay": mat("clay", (0.58, 0.45, 0.32), 0.95, "px_mud", 2.0),
    "wood": mat("wood", (0.5, 0.36, 0.24), 0.8, "px_planks", 1.0),
    "wood_d": mat("wood_d", (0.33, 0.23, 0.15), 0.8, "px_planks", 1.0),
    "shingle": mat("shingle", (0.36, 0.29, 0.23), 0.9, "px_shingle", 1.1),
    "shingle2": mat("shingle2", (0.44, 0.36, 0.28), 0.9, "px_shingle", 1.1),
    "stone": mat("stone", (0.62, 0.6, 0.56), 0.95, "px_stone", 1.2),
    "frame": mat("frame", BAND, 0.7),
    "glass": mat("glass", (0.1, 0.12, 0.14), 0.3),
    "corn": mat("corn", (0.9, 0.68, 0.16), 0.7),
    "pepper": mat("pepper", (0.72, 0.12, 0.08), 0.6),
    "pot": mat("pot", (0.62, 0.32, 0.18), 0.8),
    "rug": mat("rug", (0.62, 0.16, 0.12), 0.95),
    "rug2": mat("rug2", (0.15, 0.15, 0.12), 0.95),
    "flower": mat("flower", (0.85, 0.2, 0.25), 0.8),
    "leaf": mat("leaf", (0.2, 0.38, 0.15), 0.8),
}

def box(name, c, s, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=rot)
    o = bpy.context.object; o.name = name; o.scale = s
    o.data.materials.append(M[m]); return o

def cyl(name, c, r, h, m, verts=8, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=h, location=c, rotation=rot)
    o = bpy.context.object; o.name = name; o.data.materials.append(M[m]); return o

def sphere(name, c, r, m, sc=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=r, location=c)
    o = bpy.context.object; o.name = name; o.scale = sc; o.data.materials.append(M[m]); return o

# layout: front faces -Y (toward the camera). House body x in [-W/2, W/2], y in [0, D]; porch y in [-P, 0]
W, D, P = [9.0, 7.2, 8.2][variant], 3.8, 1.3
PL = 0.45          # raised clay plinth (the prispă floor)
WH = 2.6          # wall height above the plinth

# plinth: clay floor, white-washed edge with the painted band
box("plinth", (0, (D - P) / 2, PL / 2), (W + 0.3, D + P + 0.3, PL), "wall")
box("plinth_band", (0, -P - 0.16, PL * 0.45), (W + 0.32, 0.02, PL * 0.9), "band")
box("porch_floor", (0, -P / 2, PL + 0.01), (W, P, 0.02), "clay")
# stone steps up to the porch
for k in range(2):
    box("step%d" % k, (0.0, -P - 0.35 - k * 0.3, PL - 0.15 - k * 0.15), (1.4, 0.32, 0.18), "stone")

# walls and the blue band along their foot
box("walls", (0, D / 2, PL + WH / 2), (W, D, WH), "wall")
box("wall_band", (0, -0.01, PL + 0.2), (W + 0.01, 0.02, 0.4), "band")
for sx in (-1, 1):
    box("side_band", (sx * (W / 2 + 0.01), D / 2, PL + 0.2), (0.02, D, 0.4), "band")

# front door (plank door in a painted frame) and windows with shutters
box("door_frame", (0.6, -0.03, PL + 0.95), (1.05, 0.05, 1.9), "frame")
box("door", (0.6, -0.06, PL + 0.92), (0.85, 0.04, 1.78), "wood")
for i in range(4):
    box("door_plank", (0.6 - 0.32 + i * 0.21, -0.085, PL + 0.92), (0.02, 0.01, 1.7), "wood_d")
def window(x, y, face):   # face: 'front' or 'side' (+/-1 for side)
    if face == "front":
        box("wf", (x, y - 0.03, PL + 1.05), (0.85, 0.05, 0.85), "frame")
        box("wg", (x, y - 0.06, PL + 1.05), (0.65, 0.02, 0.65), "glass")
        box("wm1", (x, y - 0.075, PL + 1.05), (0.05, 0.02, 0.65), "frame")
        box("wm2", (x, y - 0.075, PL + 1.05), (0.65, 0.02, 0.05), "frame")
        for sx in (-1, 1):
            box("shutter", (x + sx * 0.66, y - 0.05, PL + 1.05), (0.42, 0.04, 0.85), "frame")
        box("sill", (x, y - 0.12, PL + 0.6), (0.95, 0.18, 0.06), "wood")
        cyl("flowerpot", (x - 0.2, y - 0.14, PL + 0.7), 0.09, 0.15, "pot")
        sphere("geranium", (x - 0.2, y - 0.14, PL + 0.84), 0.12, "flower")
        cyl("flowerpot", (x + 0.22, y - 0.14, PL + 0.7), 0.09, 0.15, "pot")
        sphere("geranium", (x + 0.22, y - 0.14, PL + 0.84), 0.11, "leaf")
    else:
        s = face
        box("wf", (s * (W / 2 + 0.03), y, PL + 1.05), (0.05, 0.75, 0.75), "frame")
        box("wg", (s * (W / 2 + 0.06), y, PL + 1.05), (0.02, 0.58, 0.58), "glass")
for x in [(-2.9, -1.2, 2.6), (-2.3, 2.2), (-2.6, -1.0, 2.4)][variant]:
    window(x, 0.0, "front")
window(0, D * 0.5, -1); window(0, D * 0.5, 1)

# carved porch posts: a turned post (stacked rings), a capital and two curved brackets under the beam
posts = [6, 4, 5][variant]
xs = [-W / 2 + 0.25 + i * (W - 0.5) / (posts - 1) for i in range(posts)]
TOP = PL + WH
for x in xs:
    y = -P + 0.15
    cyl("post", (x, y, PL + WH / 2), 0.09, WH, "wood", 8)
    for z, r in ((PL + 0.1, 0.14), (PL + 0.9, 0.12), (PL + 1.05, 0.1), (PL + 1.6, 0.12), (TOP - 0.25, 0.13)):
        cyl("ring", (x, y, z), r, 0.08, "wood_d", 8)
    box("cap", (x, y, TOP - 0.06), (0.32, 0.24, 0.12), "wood_d")
    for sx in (-1, 1):   # brackets: short diagonal braces, the carved "console"
        box("brace", (x + sx * 0.28, y, TOP - 0.3), (0.5, 0.08, 0.08), "wood", (0, sx * math.radians(38), 0))
box("beam", (0, -P + 0.15, TOP + 0.05), (W + 0.4, 0.22, 0.16), "wood_d")
# a low carved rail between two posts at each end only (open front, no bars)
for x0, x1 in ((xs[0], xs[1]), (xs[-2], xs[-1])):
    box("rail", ((x0 + x1) / 2, -P + 0.15, PL + 0.75), (x1 - x0, 0.08, 0.07), "wood")
    box("rail_lo", ((x0 + x1) / 2, -P + 0.15, PL + 0.2), (x1 - x0, 0.08, 0.06), "wood")
    for k in range(1, 4):
        xx = x0 + (x1 - x0) * k / 4
        box("baluster", (xx, -P + 0.15, PL + 0.48), (0.07, 0.05, 0.5), "wood")
    box("rug", ((x0 + x1) / 2, -P + 0.2, PL + 0.55), (x1 - x0 - 0.2, 0.03, 0.45), "rug")
    box("rug_stripe", ((x0 + x1) / 2, -P + 0.18, PL + 0.55), (x1 - x0 - 0.2, 0.03, 0.08), "rug2")

# exposed rafter ends along the eave
for i in range(16):
    x = -W / 2 - 0.4 + i * (W + 0.8) / 15
    box("rafter", (x, -P - 0.25, TOP + 0.14), (0.08, 0.6, 0.08), "wood_d", (math.radians(-20), 0, 0))

# steep hipped roof of wooden shingles, overhanging past the posts
ov = 0.35
x0, x1, y0, y1 = -W / 2 - ov, W / 2 + ov, -P - ov, D + ov
RH = 4.0
ridge = (W + 2 * ov) * 0.18
bm = bmesh.new()
v = [bm.verts.new(p) for p in [(x0, y0, TOP + 0.1), (x1, y0, TOP + 0.1), (x1, y1, TOP + 0.1), (x0, y1, TOP + 0.1),
                                (-ridge, (y0 + y1) / 2, TOP + RH), (ridge, (y0 + y1) / 2, TOP + RH)]]
for f in [(0, 1, 5, 4), (1, 2, 5), (2, 3, 4, 5), (3, 0, 4)]:
    bm.faces.new([v[i] for i in f])
me = bpy.data.meshes.new("roof"); bm.to_mesh(me); bm.free()
roof = bpy.data.objects.new("roof", me); col.objects.link(roof); roof.data.materials.append(M["shingle"])
# the smoke vent ("fumar") on the ridge, with its little roof
box("vent", (0, (y0 + y1) / 2, TOP + RH + 0.15), (0.6, 0.45, 0.35), "wood_d")
box("vent_roof", (0, (y0 + y1) / 2, TOP + RH + 0.42), (0.8, 0.65, 0.08), "shingle2")

# life on the porch: a bench (laviță), clay jugs, strings of corn and red peppers under the eave
box("bench", (-2.0, -0.45, PL + 0.42), (1.8, 0.4, 0.07), "wood")
for sx in (-0.75, 0.75):
    box("bench_leg", (-2.0 + sx, -0.45, PL + 0.2), (0.07, 0.35, 0.4), "wood_d")
for i, x in enumerate((1.7, 1.95)):
    cyl("jug", (x, -0.35, PL + 0.18), 0.12, 0.34, "pot", 10)
for x in (xs[1] + 0.35, xs[-2] - 0.35):
    for k in range(5):
        sphere("corn", (x, -P + 0.25, TOP - 0.35 - k * 0.17), 0.07, "corn", (1, 1, 1.5))
for x in (xs[2] + 0.4,):
    for k in range(6):
        sphere("pepper", (x, -P + 0.25, TOP - 0.3 - k * 0.12), 0.05, "pepper", (1, 1, 1.6))
# a woodpile against the side wall
for k in range(3):
    for j in range(4 - k):
        cyl("log", (W / 2 + 0.35, 0.6 + j * 0.24 + k * 0.12, 0.12 + k * 0.2), 0.1, 1.1, "wood", 8, (0, 0, 0)).rotation_euler = (math.radians(90), 0, 0)

# world-scaled cube-projected UVs, so every texture tiles at its real size whatever the piece's shape
for o in [o for o in col.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    m = o.data.materials[0].name if o.data.materials else ""
    if m not in SCALE: continue
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=SCALE[m], scale_to_bounds=False, correct_aspect=False)
    bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
print("wrote", out)
