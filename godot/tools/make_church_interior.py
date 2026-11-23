# Blender models for the hall church interior of Biertan (the sacristy level), rendered with tools/render_iso.py.
# Usage: python3 tools/make_church_interior.py out.glb <altar|font|stalls|stalls_e|pew|pier|window>
import bpy, bmesh, sys, math, os
from PIL import Image
from mathutils import Euler, Vector

out, KIND = sys.argv[-2], sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
col = bpy.context.scene.collection
TEX = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures"); TMP = "/tmp/ci_tex"; os.makedirs(TMP, exist_ok=True)
SCALE = {}

def mat(name, rgb, rough=0.85, tex=None, tile=1.0, emit=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough
    if tex:
        im = Image.open(os.path.join(TEX, tex + "_diff_1k.png")).convert("RGB"); px = im.load(); w, h = im.size
        lum = [0.299 * px[x, y][0] + 0.587 * px[x, y][1] + 0.114 * px[x, y][2] for y in range(h) for x in range(w)]; avg = sum(lum) / len(lum)
        o = Image.new("RGB", im.size); op = o.load()
        for y in range(h):
            for x in range(w):
                l = lum[y * w + x] / avg
                op[x, y] = tuple(int(min(255, max(0, c * 255 * (0.55 + 0.45 * l)))) for c in rgb)
        path = os.path.join(TMP, name + ".png"); o.save(path)
        tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(path); tn.interpolation = "Closest"
        nt.links.new(tn.outputs["Color"], b.inputs["Base Color"]); SCALE[name] = tile
    else:
        b.inputs["Base Color"].default_value = (*rgb, 1)
    if emit:
        b.inputs["Emission Color"].default_value = (*rgb, 1); b.inputs["Emission Strength"].default_value = emit
    return m

M = {
    "plaster": mat("plaster", (0.78, 0.74, 0.66), 0.95, "px_plaster0", 2.0),
    "stone": mat("stone", (0.86, 0.82, 0.74), 0.9, "px_stone", 1.2),
    "shaft": mat("shaft", (0.5, 0.46, 0.4), 0.9),
    "wood": mat("wood", (0.36, 0.23, 0.13), 0.7, "px_planks", 1.0),
    "wood_l": mat("wood_l", (0.5, 0.34, 0.2), 0.7, "px_planks", 1.0),
    "gold": mat("gold", (0.9, 0.68, 0.2), 0.35),
    "glass": mat("glass", (1.0, 0.93, 0.7), 0.4, emit=1.6),
    "red": mat("red", (0.62, 0.1, 0.1), 0.8), "blue": mat("blue", (0.15, 0.25, 0.5), 0.8),
    "green": mat("green", (0.2, 0.4, 0.22), 0.8), "ochre": mat("ochre", (0.78, 0.55, 0.2), 0.8),
    "dark": mat("dark", (0.1, 0.07, 0.05), 0.8), "skin": mat("skin", (0.85, 0.7, 0.55), 0.8),
}

def box(c, s, m, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=c, rotation=rot); o = bpy.context.object; o.scale = s; o.data.materials.append(M[m]); return o
def cyl(c, r, h, m, v=12, rot=(0, 0, 0), r2=None):
    if r2 is None: bpy.ops.mesh.primitive_cylinder_add(vertices=v, radius=r, depth=h, location=c, rotation=rot)
    else: bpy.ops.mesh.primitive_cone_add(vertices=v, radius1=r, radius2=r2, depth=h, location=c, rotation=rot)
    o = bpy.context.object; o.data.materials.append(M[m]); return o
def tri(a, b, c, m):
    bm = bmesh.new(); vs = [bm.verts.new(p) for p in (a, b, c)]; bm.faces.new(vs)
    me = bpy.data.meshes.new("t"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("t", me); col.objects.link(o); o.data.materials.append(M[m])
    bm2 = bmesh.new(); vs = [bm2.verts.new(p) for p in (c, b, a)]; bm2.faces.new(vs); me2 = bpy.data.meshes.new("t2"); bm2.to_mesh(me2); bm2.free()
    o2 = bpy.data.objects.new("t2", me2); col.objects.link(o2); o2.data.materials.append(M[m])

def lancet(x, z0, w, h, y=0.0, glass=True):
    """A pointed window in the wall plane y (front = -y): stone frame, glowing glass, mullions and a tracery head."""
    box((x, y - 0.05, z0 + h * 0.4), (w + 0.3, 0.14, h * 0.8), "stone")
    box((x, y - 0.11, z0 + h * 0.4), (w, 0.05, h * 0.8), "glass")
    hh = w * 0.9
    tri((x - w / 2 - 0.15, y - 0.12, z0 + h * 0.8), (x + w / 2 + 0.15, y - 0.12, z0 + h * 0.8), (x, y - 0.12, z0 + h * 0.8 + hh + 0.2), "stone")
    tri((x - w / 2, y - 0.15, z0 + h * 0.8), (x + w / 2, y - 0.15, z0 + h * 0.8), (x, y - 0.15, z0 + h * 0.8 + hh), "glass")
    for k in (-1, 0, 1): box((x + k * w * 0.28, y - 0.16, z0 + h * 0.4), (0.07, 0.07, h * 0.8), "stone")
    box((x, y - 0.16, z0 + h * 0.62), (w, 0.07, 0.07), "stone")
    cyl((x, y - 0.18, z0 + h * 0.8 + 0.18), w * 0.16, 0.06, "stone", 10, (math.radians(90), 0, 0))
    box((x, y - 0.1, z0 - 0.05), (w + 0.5, 0.26, 0.12), "stone")

if KIND == "altar":   # the winged Gothic polyptych: stone mensa, carved predella, a niched shrine with figures, open painted wings, a gilded openwork canopy with crocketed spires
    M["wood"] = mat("wood2", (0.2, 0.12, 0.07), 0.6, "px_planks", 1.0); M["gold"] = mat("gold2", (0.95, 0.72, 0.22), 0.3, emit=0.35)
    M["blue"] = mat("blue2", (0.08, 0.13, 0.36), 0.8); M["red"] = mat("red2", (0.5, 0.07, 0.07), 0.8)
    M["green"] = mat("green2", (0.12, 0.3, 0.16), 0.8); M["ochre"] = mat("ochre2", (0.66, 0.42, 0.12), 0.8)
    M["cloth"] = mat("cloth", (0.9, 0.88, 0.8), 0.95)
    def gfig(x, z, y, h, body, sc=1.0):   # a carved saint: robe, head and halo
        cyl((x, y, z + h * 0.3), 0.17 * sc, h * 0.6, body, 8, r2=0.08 * sc)
        sphere = lambda c, r, m: (bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=5, radius=r, location=c), bpy.context.object.data.materials.append(M[m]))
        sphere((x, y, z + h * 0.68), 0.09 * sc, "skin"); cyl((x, y - 0.03, z + h * 0.7), 0.14 * sc, 0.02, "gold", 10, (math.radians(90), 0, 0))
    def gpanel(x, z, w, h, body, y=-0.33):   # a painted wing scene in a gilded frame
        box((x, y, z), (w + 0.1, 0.05, h + 0.1), "gold"); box((x, y - 0.03, z), (w, 0.04, h), body)
        gfig(x, z - h * 0.4, y - 0.06, h * 0.8, "red" if body != "red" else "blue", 0.9)
        tri((x - w / 2, y - 0.05, z + h / 2), (x + w / 2, y - 0.05, z + h / 2), (x, y - 0.05, z + h / 2 + w * 0.35), "gold")
    # stone steps and mensa with a white cloth
    box((0, -0.9, 0.1), (6.2, 2.4, 0.2), "stone"); box((0, -0.6, 0.3), (5.6, 1.8, 0.2), "stone")
    box((0, 0, 0.9), (3.6, 1.0, 0.8), "stone"); box((0, -0.55, 0.85), (3.7, 0.12, 0.85), "cloth"); box((0, 0, 1.33), (3.8, 1.1, 0.06), "cloth")
    box((0, -0.62, 0.85), (1.2, 0.04, 0.6), "gold")
    # predella with carved busts
    box((0, 0.1, 1.75), (4.6, 0.8, 0.9), "wood"); box((0, -0.32, 1.75), (4.5, 0.05, 0.8), "gold")
    for k in range(5): gfig(-1.7 + k * 0.85, 1.5, -0.38, 0.55, ("red", "blue", "green", "ochre", "red")[k], 0.9)
    # the shrine: a deep niche under a pointed arch, with the Virgin and two saints on blue ground
    box((0, 0.15, 4.0), (2.3, 0.9, 4.2), "wood"); box((0, -0.32, 3.75), (1.9, 0.05, 3.3), "gold")
    box((0, -0.36, 3.75), (1.7, 0.05, 3.1), "blue")
    for sx in (-1, 1): box((sx * 0.95, -0.4, 3.75), (0.12, 0.2, 3.3), "gold")
    tri((-1.0, -0.38, 5.4), (1.0, -0.38, 5.4), (0, -0.38, 6.4), "gold"); tri((-0.8, -0.42, 5.4), (0.8, -0.42, 5.4), (0, -0.42, 6.15), "blue")
    gfig(0, 2.3, -0.5, 2.7, "red", 1.9); gfig(-0.62, 2.3, -0.5, 1.8, "green", 1.5); gfig(0.62, 2.3, -0.5, 1.8, "ochre", 1.5)
    for k in range(9): box((-0.7 + (k % 3) * 0.7, -0.4, 4.9 + (k // 3) * 0.25), (0.08, 0.02, 0.08), "gold")   # gilded stars on the blue
    # open wings, angled forward, two rows of painted panels each
    for sx in (-1, 1):
        pivot = Vector((sx * 1.15, -0.3, 0))
        for r in range(2):
            for c in range(2):
                bx = sx * (1.8 + c * 0.9); bz = 4.7 - r * 1.75
                body = ("red", "blue", "green", "ochre")[(r * 2 + c + (sx > 0)) % 4]
                gpanel(bx, bz, 0.8, 1.45, body, y=-0.42 + c * 0.03 * 0)
        box((sx * 2.25, -0.2, 3.9), (2.1, 0.14, 3.9), "wood")
    # the gilded openwork canopy: stacked pointed arches, then the crocketed spires
    for k, (w, z) in enumerate(((2.6, 6.4), (2.0, 7.0), (1.4, 7.6))):
        tri((-w / 2, -0.2, z), (w / 2, -0.2, z), (0, -0.2, z + w * 0.62), "gold"); tri((-w / 2 + 0.2, -0.25, z), (w / 2 - 0.2, -0.25, z), (0, -0.25, z + w * 0.5), "wood")
    for k, (px, hh) in enumerate(((-2.6, 2.2), (-1.8, 3.2), (-1.0, 2.6), (0, 4.4), (1.0, 2.6), (1.8, 3.2), (2.6, 2.2))):
        z0 = 5.6 if abs(px) < 1.1 else 5.9 if abs(px) < 2 else 5.9
        z0 = 6.3 if abs(px) < 1.1 else 5.9
        cyl((px, -0.1, z0 + hh / 2), 0.1, hh, "gold", 6, r2=0.0)
        for t in range(int(hh * 2.2)): box((px, -0.1, z0 + 0.35 + t * 0.42), (0.26, 0.04, 0.07), "gold")
    box((0, -0.1, 11.6), (0.1, 0.1, 0.8), "gold"); box((0, -0.1, 11.7), (0.5, 0.1, 0.1), "gold")   # a cross on the top
elif KIND == "font":
    cyl((0, 0, 0.3), 0.32, 0.6, "stone", 10); cyl((0, 0, 0.7), 0.6, 0.35, "stone", 12); cyl((0, 0, 0.9), 0.55, 0.08, "dark", 12); cyl((0, 0, 0.35), 0.5, 0.12, "stone", 10)
    cyl((0, 0, 0.98), 0.36, 0.5, "wood", 8, r2=0.1)   # the wooden cover, a small cone
elif KIND in ("stalls", "stalls_e"):   # a run of carved choir stalls along a side wall, backs to the wall
    m = -1 if KIND == "stalls" else 1
    L = 5.2
    box((m * 0.45, 0, 1.4), (0.18, L, 2.8), "wood")
    for k in range(7):
        y = -L / 2 + 0.4 + k * (L - 0.8) / 6
        box((m * 0.35, y, 1.0), (0.12, 0.12, 2.0), "wood_l"); box((m * 0.38, y, 2.7), (0.4, 0.2, 0.2), "wood_l")
        cyl((m * 0.4, y, 3.05), 0.12, 0.4, "wood_l", 6, r2=0.0)
        box((m * 0.4, y + (L - 0.8) / 12, 1.7), (0.08, (L - 0.8) / 6 - 0.2, 1.1), "wood")      # panel between the posts
    box((m * 0.5, 0, 2.95), (0.46, L, 0.16), "wood_l"); box((m * 0.2, 0, 3.2), (0.1, L, 0.08), "gold")
    box((m * 1.1, 0, 0.5), (1.0, L, 0.12), "wood"); box((m * 1.1, 0, 0.25), (0.9, L - 0.1, 0.5), "wood_l")        # the seat
    box((m * 1.9, 0, 0.55), (0.2, L, 1.1), "wood")                                                               # the front desk
    box((m * 1.95, 0, 1.15), (0.5, L, 0.1), "wood_l")
elif KIND == "pew":
    box((0, 0, 0.45), (3.0, 0.5, 0.1), "wood_l"); box((0, 0.3, 0.9), (3.0, 0.1, 0.9), "wood"); box((0, 0.3, 1.38), (3.1, 0.18, 0.1), "wood_l")
    for sx in (-1, 1):
        box((sx * 1.5, 0.1, 0.55), (0.1, 0.8, 1.1), "wood"); box((sx * 1.5, 0.1, 1.15), (0.14, 0.9, 0.1), "wood_l")
        box((sx * 1.5, 0.1, 0.3), (0.12, 0.7, 0.6), "wood_l")
    box((0, -0.05, 0.22), (2.9, 0.3, 0.08), "wood"); box((0, 0.2, 0.05), (3.0, 0.6, 0.1), "wood")
elif KIND == "pier":   # a slender clustered pier: plinth, shaft, capital and the ribs that spring into the net vault
    box((0, 0, 0.2), (1.1, 1.1, 0.4), "shaft")
    cyl((0, 0, 3.3), 0.42, 5.8, "shaft", 10)
    for k in range(4):
        a = math.radians(45 + 90 * k); cyl((math.cos(a) * 0.38, math.sin(a) * 0.38, 3.2), 0.12, 5.6, "shaft", 6)
    cyl((0, 0, 6.3), 0.62, 0.3, "shaft", 10)
    cyl((0, 0, 6.75), 0.5, 0.6, "shaft", 10, r2=0.9)
elif KIND == "window":   # a plaster wall slab with two tall pointed windows
    box((0, 0.2, 2.0), (6.6, 0.6, 4.0), "plaster")
    box((0, 0.1, 0.1), (6.8, 0.8, 0.2), "stone"); box((0, 0.1, 4.05), (6.8, 0.8, 0.14), "stone")
    for x in (-1.6, 1.6): lancet(x, 0.7, 1.15, 2.7, y=-0.1)
    for x in (-3.0, 3.0):   # buttress strips
        box((x, -0.05, 2.0), (0.32, 0.2, 4.0), "stone")

for o in [o for o in col.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    n = o.data.materials[0].name if o.data.materials else ""
    if n not in SCALE: continue
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=SCALE[n], scale_to_bounds=False, correct_aspect=False); bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB"); print("wrote", out)
