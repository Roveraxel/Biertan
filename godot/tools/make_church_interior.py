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
    "plaster": mat("plaster", (0.58, 0.56, 0.52), 0.95, "px_plaster0", 2.0),
    "stone": mat("stone", (0.5, 0.48, 0.45), 0.9, "px_stone", 1.2),
    "shaft": mat("shaft", (0.2, 0.19, 0.17), 0.9),
    "wood": mat("wood", (0.14, 0.09, 0.05), 0.7, "px_planks", 1.0),
    "wood_l": mat("wood_l", (0.24, 0.15, 0.09), 0.7, "px_planks", 1.0),
    "gold": mat("gold", (0.9, 0.68, 0.2), 0.35),
    "glass": mat("glass", (0.8, 0.58, 0.26), 0.4, emit=1.1), "glass_b": mat("glass_b", (0.22, 0.34, 0.7), 0.4, emit=1.0),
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
    for k in range(3): box((x, y - 0.12, z0 + h * (0.1 + k * 0.28)), (w, 0.06, 0.05), "stone")   # transoms
    hh = w * 0.9
    tri((x - w / 2 - 0.15, y - 0.12, z0 + h * 0.8), (x + w / 2 + 0.15, y - 0.12, z0 + h * 0.8), (x, y - 0.12, z0 + h * 0.8 + hh + 0.2), "stone")
    tri((x - w / 2, y - 0.15, z0 + h * 0.8), (x + w / 2, y - 0.15, z0 + h * 0.8), (x, y - 0.15, z0 + h * 0.8 + hh), "glass_b")
    for k in (-1, 0, 1): box((x + k * w * 0.28, y - 0.16, z0 + h * 0.4), (0.07, 0.07, h * 0.8), "stone")
    box((x, y - 0.16, z0 + h * 0.62), (w, 0.07, 0.07), "stone")
    cyl((x, y - 0.18, z0 + h * 0.8 + 0.18), w * 0.16, 0.06, "stone", 10, (math.radians(90), 0, 0))
    box((x, y - 0.1, z0 - 0.05), (w + 0.5, 0.26, 0.12), "stone")

if KIND == "altar":   # the winged Gothic polyptych with carved figures: Virgin and Child in the shrine, Christ above, saints on the wings
    M["wood"] = mat("wood2", (0.08, 0.05, 0.03), 0.6, "px_planks", 1.0); M["gold"] = mat("gold2", (0.46, 0.33, 0.1), 0.5)
    M["blue"] = mat("blue2", (0.025, 0.04, 0.14), 0.8); M["red"] = mat("red2", (0.2, 0.03, 0.03), 0.8)
    M["green"] = mat("green2", (0.04, 0.12, 0.07), 0.8); M["ochre"] = mat("ochre2", (0.3, 0.18, 0.05), 0.8)
    M["cloth"] = mat("cloth", (0.46, 0.44, 0.4), 0.95); M["hair"] = mat("hair", (0.12, 0.07, 0.04), 0.9); M["cream"] = mat("cream", (0.66, 0.6, 0.46), 0.9)
    def ball(c, r, m, sc=(1, 1, 1)):
        bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=7, radius=r, location=c); o = bpy.context.object; o.scale = sc; o.data.materials.append(M[m]); return o
    def halo(c, r, cross=False):
        cyl(c, r, 0.03, "gold", 16, (math.radians(90), 0, 0)); cyl((c[0], c[1] + 0.015, c[2]), r * 0.78, 0.034, "dark_g", 16, (math.radians(90), 0, 0))
        if cross:
            box((c[0], c[1] - 0.03, c[2]), (0.05, 0.02, r * 1.5), "gold"); box((c[0], c[1] - 0.03, c[2] + r * 0.1), (r * 1.5, 0.02, 0.05), "gold")
    M["dark_g"] = mat("dark_g", (0.2, 0.14, 0.05), 0.8)
    def robe(x, z, y, h, w, m, folds=5):   # a draped robe: a tapering body with fold ridges down the front
        cyl((x, y, z + h * 0.5), w, h, m, 12, r2=w * 0.45)
        for k in range(folds):
            fx = x + (k - (folds - 1) / 2) * w * 0.34
            box((fx, y - w * 0.82 * (1 - abs(k - (folds - 1) / 2) * 0.18), z + h * 0.4), (0.035, 0.05, h * 0.78), m, (0, 0, 0))
    def head(x, z, y, r, beard=False, veil=None):
        ball((x, y, z), r, "skin", (1, 1, 1.12))
        ball((x, y + r * 0.2, z + r * 0.1), r * 1.06, "hair" if not veil else veil, (1, 0.9, 1.0)) if True else None
        ball((x, y - r * 0.85, z - r * 0.1), r * 0.55, "skin", (0.8, 0.5, 0.8)) if False else None
        box((x - r * 0.35, y - r * 0.92, z + r * 0.12), (0.025, 0.02, 0.02), "dark"); box((x + r * 0.35, y - r * 0.92, z + r * 0.12), (0.025, 0.02, 0.02), "dark")
        if beard: cyl((x, y - r * 0.6, z - r * 0.8), r * 0.7, r * 1.3, "hair", 8, r2=0.01)
    def madonna(x, z, y, s):
        robe(x, z, y, 2.0 * s, 0.42 * s, "blue", 7)
        for sx in (-1, 1):   # the mantle falls in two heavy drapes
            box((x + sx * 0.38 * s, y - 0.12 * s, z + 0.9 * s), (0.16 * s, 0.2 * s, 1.7 * s), "blue", (0, 0, sx * 0.2))
        cyl((x, y - 0.12 * s, z + 0.65 * s), 0.33 * s, 1.2 * s, "red", 10, r2=0.18 * s)   # red gown showing at the breast
        head(x, z + 2.05 * s, y - 0.02, 0.2 * s, veil="blue")
        ball((x, y + 0.02, z + 2.12 * s), 0.27 * s, "blue", (1.05, 1, 0.85))   # the veil over the head
        cyl((x, y + 0.01, z + 2.08 * s), 0.1 * s, 0.1 * s, "gold", 8, r2=0.14 * s)   # a small crown
        halo((x, y + 0.1, z + 2.1 * s), 0.34 * s)
        # the Child on her left arm
        box((x + 0.28 * s, y - 0.3 * s, z + 1.2 * s), (0.5 * s, 0.14 * s, 0.14 * s), "blue", (0, 0, 0.5))
        cyl((x + 0.36 * s, y - 0.34 * s, z + 1.05 * s), 0.16 * s, 0.6 * s, "cream", 8, r2=0.1 * s)
        head(x + 0.36 * s, z + 1.46 * s, y - 0.34 * s, 0.11 * s); halo((x + 0.36 * s, y - 0.26 * s, z + 1.48 * s), 0.19 * s)
        box((x + 0.18 * s, y - 0.4 * s, z + 1.25 * s), (0.12 * s, 0.1 * s, 0.1 * s), "skin")
    def christ(x, z, y, s):
        robe(x, z, y, 1.9 * s, 0.38 * s, "red", 6)
        box((x - 0.14 * s, y - 0.3 * s, z + 1.0 * s), (0.12 * s, 0.08 * s, 1.6 * s), "blue", (0, 0, -0.08))   # the mantle band across the chest
        head(x, z + 1.95 * s, y - 0.02, 0.19 * s, beard=True)
        for sx in (-1, 1): box((x + sx * 0.17 * s, y + 0.02, z + 1.8 * s), (0.07 * s, 0.1 * s, 0.4 * s), "hair")   # long hair
        halo((x, y + 0.1, z + 2.0 * s), 0.34 * s, cross=True)
        box((x + 0.42 * s, y - 0.25 * s, z + 1.5 * s), (0.08 * s, 0.1 * s, 0.5 * s), "red", (0, 0, -0.5)); ball((x + 0.55 * s, y - 0.28 * s, z + 1.75 * s), 0.07 * s, "skin")   # the blessing hand
        ball((x - 0.4 * s, y - 0.3 * s, z + 1.25 * s), 0.14 * s, "gold"); box((x - 0.4 * s, y - 0.3 * s, z + 1.46 * s), (0.04 * s, 0.04 * s, 0.2 * s), "gold")   # the orb with a cross
    def saint(x, z, y, s, robe_m, book=True):
        robe(x, z, y, 1.6 * s, 0.34 * s, robe_m, 5)
        head(x, z + 1.65 * s, y - 0.02, 0.17 * s, beard=(robe_m == "green")); halo((x, y + 0.08, z + 1.68 * s), 0.28 * s)
        if book: box((x + 0.18 * s, y - 0.32 * s, z + 1.0 * s), (0.22 * s, 0.07 * s, 0.3 * s), "gold", (0, 0, 0.2))
    # stone steps and mensa with a white cloth
    box((0, -0.9, 0.1), (6.2, 2.4, 0.2), "stone"); box((0, -0.6, 0.3), (5.6, 1.8, 0.2), "stone")
    box((0, 0, 0.9), (3.6, 1.0, 0.8), "stone"); box((0, -0.55, 0.85), (3.7, 0.12, 0.85), "cloth"); box((0, 0, 1.33), (3.8, 1.1, 0.06), "cloth")
    box((0, -0.62, 0.85), (1.2, 0.04, 0.6), "gold")
    # predella with a row of carved busts
    box((0, 0.1, 1.75), (4.6, 0.8, 0.9), "wood"); box((0, -0.32, 1.75), (4.5, 0.05, 0.8), "gold")
    for k in range(5):
        x = -1.7 + k * 0.85; saint(x, 1.38, -0.34, 0.33, ("red", "blue", "green", "ochre", "red")[k], book=False)
    # the shrine: a deep niche on a starry blue ground, Virgin and Child standing in it
    box((0, 0.15, 4.0), (2.3, 0.9, 4.2), "wood"); box((0, -0.32, 3.75), (1.9, 0.05, 3.3), "gold"); box((0, -0.36, 3.75), (1.7, 0.05, 3.1), "blue")
    for sx in (-1, 1): box((sx * 0.95, -0.4, 3.75), (0.12, 0.2, 3.3), "gold")
    tri((-1.0, -0.38, 5.4), (1.0, -0.38, 5.4), (0, -0.38, 6.4), "gold"); tri((-0.8, -0.42, 5.4), (0.8, -0.42, 5.4), (0, -0.42, 6.15), "blue")
    for k in range(12): box((-0.65 + (k % 4) * 0.43, -0.4, 4.1 + (k // 4) * 0.5), (0.07, 0.02, 0.07), "gold")
    madonna(0, 2.15, -0.55, 1.15)
    ball((0, -0.4, 5.85), 0.1, "gold")
    # open wings: a standing saint in each painted niche
    for sx in (-1, 1):
        for r in range(2):
            for c in range(2):
                bx = sx * (1.8 + c * 0.9); bz = 4.7 - r * 1.75
                box((bx, -0.4, bz), (0.82, 0.05, 1.5), "gold"); box((bx, -0.43, bz), (0.72, 0.04, 1.4), ("blue", "red", "green", "ochre")[(r * 2 + c + (sx > 0)) % 4])
                saint(bx, bz - 0.68, -0.5, 0.82, ("red", "blue", "green", "ochre")[(r * 2 + c + 1 + (sx > 0)) % 4])
        box((sx * 2.25, -0.2, 3.9), (2.1, 0.14, 3.9), "wood")
        for c in range(2):
            gx = sx * (1.8 + c * 0.9)
            tri((gx - 0.45, -0.42, 5.5), (gx + 0.45, -0.42, 5.5), (gx, -0.42, 6.35), "gold"); tri((gx - 0.32, -0.46, 5.5), (gx + 0.32, -0.46, 5.5), (gx, -0.46, 6.05), "wood")
            cyl((gx, -0.35, 6.55), 0.07, 0.7, "gold", 6, r2=0.0)
        cyl((sx * 3.25, -0.2, 6.1), 0.1, 2.4, "gold", 6, r2=0.0)
    # the gilded openwork canopy with Christ in the gable
    for k, (w, z) in enumerate(((2.6, 6.4), (2.0, 7.0), (1.4, 7.6))):
        tri((-w / 2, -0.2, z), (w / 2, -0.2, z), (0, -0.2, z + w * 0.62), "gold"); tri((-w / 2 + 0.2, -0.25, z), (w / 2 - 0.2, -0.25, z), (0, -0.25, z + w * 0.5), "blue")
    christ(0, 6.45, -0.3, 0.46)
    for k, (px, hh) in enumerate(((-2.6, 2.2), (-1.8, 3.2), (-1.0, 2.6), (0, 4.4), (1.0, 2.6), (1.8, 3.2), (2.6, 2.2))):
        z0 = 6.3 if abs(px) < 1.1 else 5.9
        if px == 0: continue
        cyl((px, -0.1, z0 + hh / 2), 0.1, hh, "gold", 6, r2=0.0)
        for t in range(int(hh * 2.2)): box((px, -0.1, z0 + 0.35 + t * 0.42), (0.26, 0.04, 0.07), "gold")
    cyl((0, -0.1, 9.4), 0.09, 3.0, "gold", 6, r2=0.0); box((0, -0.1, 11.0), (0.1, 0.1, 0.8), "gold"); box((0, -0.1, 11.1), (0.5, 0.1, 0.1), "gold")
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
elif KIND in ("arch_x", "arch_y"):   # a two-centred pointed arch springing from pier to pier (flattened lancet)
    span = 8.6 if KIND == "arch_x" else 9.0
    def pt(side, deg):   # the left arc is centred on the right springer; the right arc mirrors it
        t = math.radians(deg); x = span / 2 + span * math.cos(t); z = span * math.sin(t) * 0.55
        return Vector((x * (1 if side == -1 else -1), 0, z))
    N = 10
    for side in (-1, 1):
        for k in range(N):
            p0, p1 = pt(side, 180 - k * 60 / N), pt(side, 180 - (k + 1) * 60 / N)
            d = p1 - p0; c = (p0 + p1) / 2
            box(tuple(c), (d.length * 1.12, 0.22, 0.2), "shaft", (0, -math.atan2(d.z, d.x), 0))
    box((0, 0, span * 0.866 * 0.55 + 0.05), (0.3, 0.3, 0.2), "shaft")   # a boss at the crown
elif KIND == "window":   # a plaster wall slab with two tall pointed windows
    box((0, 0.2, 2.0), (6.6, 0.6, 4.0), "plaster")
    box((0, 0.1, 0.1), (6.8, 0.8, 0.2), "stone"); box((0, 0.1, 4.05), (6.8, 0.8, 0.14), "stone")
    for x in (-1.6, 1.6): lancet(x, 0.7, 1.15, 2.7, y=-0.1)
    for x in (-3.0, 3.0):   # buttress strips
        box((x, -0.05, 2.0), (0.32, 0.2, 4.0), "stone")

elif KIND in ("pew_blue", "pew_green", "pew_plain"):   # painted Saxon church bench: a panelled back in a village colour
    pc = {"pew_blue": "blue", "pew_green": "green", "pew_plain": "wood"}[KIND]
    box((0, 0, 0.45), (3.0, 0.5, 0.1), "wood_l"); box((0, 0.3, 0.9), (3.0, 0.1, 0.9), pc); box((0, 0.3, 1.38), (3.1, 0.18, 0.1), "wood_l")
    for k in range(5): box((-1.2 + k * 0.6, 0.24, 0.9), (0.5, 0.03, 0.7), "wood_l")
    for sx in (-1, 1):
        box((sx * 1.5, 0.1, 0.55), (0.1, 0.8, 1.1), pc); box((sx * 1.5, 0.1, 1.15), (0.14, 0.9, 0.1), "wood_l")
    box((0, 0.2, 0.05), (3.0, 0.6, 0.1), "wood")
elif KIND == "pier_round":   # a squat Romanesque drum with a cushion capital
    box((0, 0, 0.2), (1.9, 1.9, 0.4), "stone"); cyl((0, 0, 2.6), 0.85, 4.4, "stone", 14)
    box((0, 0, 5.0), (1.7, 1.7, 0.35), "shaft"); cyl((0, 0, 4.75), 0.95, 0.4, "stone", 14, r2=0.85)
elif KIND == "arch_round":   # a semicircular arcade arch between two drums
    span = 8.0; N = 14; r = span / 2
    for k in range(N):
        a0, a1 = math.pi * k / N, math.pi * (k + 1) / N
        p0 = Vector((r * math.cos(a0), 0, r * math.sin(a0) * 0.8)); p1 = Vector((r * math.cos(a1), 0, r * math.sin(a1) * 0.8))
        d = p1 - p0; c = (p0 + p1) / 2
        box(tuple(c), (d.length * 1.12, 0.5, 0.45), "stone", (0, -math.atan2(d.z, d.x), 0))
elif KIND == "window_round":   # thick plaster wall with two small round-headed windows, deep splays
    box((0, 0.3, 2.0), (6.6, 0.9, 4.0), "plaster"); box((0, 0.2, 0.1), (6.8, 1.0, 0.2), "stone"); box((0, 0.2, 4.05), (6.8, 1.0, 0.14), "stone")
    for x in (-1.5, 1.5):
        box((x, -0.12, 2.3), (0.9, 0.1, 1.6), "stone"); box((x, -0.18, 2.3), (0.55, 0.06, 1.4), "glass")
        cyl((x, -0.12, 3.1), 0.45, 0.1, "stone", 14, (math.radians(90), 0, 0)); cyl((x, -0.18, 3.1), 0.28, 0.06, "glass", 14, (math.radians(90), 0, 0))
elif KIND == "window_white":   # whitewashed wall, two tall arched windows with plain frames
    M["white"] = mat("white", (0.86, 0.84, 0.78), 0.95, "px_plaster0", 2.0)
    box((0, 0.2, 2.0), (6.6, 0.6, 4.0), "white"); box((0, 0.1, 0.1), (6.8, 0.8, 0.2), "wood_l")
    for x in (-1.6, 1.6):
        box((x, -0.1, 2.0), (1.0, 0.1, 2.4), "stone"); box((x, -0.16, 2.0), (0.8, 0.05, 2.2), "glass")
        cyl((x, -0.1, 3.2), 0.5, 0.1, "stone", 14, (math.radians(90), 0, 0)); cyl((x, -0.16, 3.2), 0.4, 0.05, "glass", 14, (math.radians(90), 0, 0))
        box((x, -0.18, 2.0), (0.06, 0.06, 2.2), "stone"); box((x, -0.18, 2.4), (0.8, 0.06, 0.06), "stone")
elif KIND == "pulpit":   # a polygonal wooden pulpit on a stem with a sounding board
    cyl((0, 0, 0.6), 0.22, 1.2, "wood", 8); cyl((0, 0, 1.5), 0.62, 1.0, "wood_l", 8, r2=0.8); cyl((0, 0, 2.05), 0.84, 0.12, "gold", 8)
    for k in range(8):
        a = math.radians(45 * k + 22); box((math.cos(a) * 0.7, math.sin(a) * 0.7, 1.55), (0.38, 0.04, 0.6), "red" if k % 2 else "blue", (0, 0, a + math.pi / 2))
    cyl((0, 0, 3.5), 0.1, 2.2, "wood", 6); cyl((0, 0, 4.7), 0.95, 0.18, "wood_l", 8); cyl((0, 0, 5.0), 0.8, 0.5, "wood", 8, r2=0.2)
    cyl((0, 0, 5.4), 0.08, 0.5, "gold", 6)
    for k in range(5): box((0.8 + k * 0.28, 0, 0.2 + k * 0.22), (0.3, 0.7, 0.12), "wood_l")
elif KIND == "altar_plain":   # a whitewashed village church: a plain wooden table, a black cross, two brass candlesticks
    M["cloth"] = mat("cloth", (0.82, 0.8, 0.74), 0.95); M["black"] = mat("black", (0.04, 0.03, 0.03), 0.6); M["brass"] = mat("brass", (0.7, 0.55, 0.2), 0.4)
    box((0, -0.7, 0.1), (4.0, 1.8, 0.2), "wood"); box((0, -0.5, 0.3), (3.3, 1.3, 0.2), "wood_l")
    box((0, 0, 0.95), (2.2, 0.9, 0.12), "wood"); box((0, -0.2, 0.58), (2.2, 0.5, 0.86), "cloth", (0.08, 0, 0)); box((0, 0, 1.03), (2.4, 1.0, 0.06), "cloth")
    box((0, 0.2, 3.0), (0.16, 0.12, 3.2), "black"); box((0, 0.2, 3.7), (1.1, 0.12, 0.16), "black")
    box((0, 0.3, 2.4), (2.2, 0.12, 2.8), "plaster"); box((0, 0.22, 2.4), (1.9, 0.05, 2.5), "blue")
    for sx in (-1, 1): cyl((sx * 0.8, 0, 1.4), 0.07, 0.8, "brass", 8); cyl((sx * 0.8, 0, 1.85), 0.1, 0.1, "brass", 8); box((sx * 0.8, 0, 1.97), (0.05, 0.05, 0.25), "cream" if "cream" in M else "cloth")
elif KIND == "altar_baroque":   # a gilt Baroque retable: four twisted columns, a painted centre, a sunburst pediment
    M["cloth"] = mat("cloth", (0.8, 0.78, 0.72), 0.95); M["gold2"] = mat("gold2", (0.62, 0.45, 0.14), 0.45)
    box((0, -0.8, 0.1), (6.0, 2.0, 0.2), "stone"); box((0, -0.5, 0.3), (5.2, 1.4, 0.2), "stone")
    box((0, 0, 0.9), (3.6, 1.0, 0.8), "stone"); box((0, -0.52, 0.85), (3.7, 0.1, 0.85), "cloth"); box((0, 0, 1.33), (3.8, 1.1, 0.06), "cloth")
    box((0, 0.2, 1.8), (5.6, 0.7, 1.0), "wood"); box((0, -0.18, 1.8), (5.4, 0.05, 0.85), "gold2")
    box((0, 0.2, 4.4), (3.6, 0.6, 4.2), "wood"); box((0, -0.15, 4.3), (3.0, 0.06, 3.5), "gold2"); box((0, -0.2, 4.3), (2.6, 0.05, 3.1), "blue")
    cyl((0, -0.24, 4.6), 0.5, 0.05, "gold", 14, (math.radians(90), 0, 0)); box((0, -0.25, 3.7), (0.7, 0.05, 1.6), "red"); box((0, -0.26, 4.9), (0.35, 0.05, 0.4), "skin")
    for sx in (-1, 1):
        for z0, hh in ((1.0, 5.0),):
            for k in range(14): box((sx * 1.9, -0.25, z0 + 0.7 + k * 0.34), (0.3, 0.3, 0.12), "gold", (0, 0, k * 0.5))
            cyl((sx * 1.9, -0.25, 3.5), 0.14, 5.0, "gold2", 8)
        box((sx * 3.2, 0.1, 3.2), (0.8, 0.5, 4.2), "wood"); cyl((sx * 3.2, -0.1, 2.0), 0.3, 1.6, "ochre", 8, r2=0.15); cyl((sx * 3.2, -0.1, 2.9), 0.15, 0.3, "skin", 8)
    box((0, -0.1, 7.2), (4.8, 0.6, 0.35), "gold2"); box((0, -0.1, 7.5), (3.6, 0.5, 0.3), "gold")
    for a in range(-4, 5): box((a * 0.34, -0.2, 8.2 + (4 - abs(a)) * 0.2), (0.07, 0.05, 1.5 - abs(a) * 0.08), "gold", (0, 0, -a * 0.2))
    cyl((0, -0.22, 8.4), 0.5, 0.05, "gold", 14, (math.radians(90), 0, 0)); cyl((0, 0.3, 9.4), 0.1, 1.2, "gold", 6)
elif KIND == "altar_triptych":   # a late Gothic stone altar with a gilt triptych, wings half open, pinnacles
    M["cloth"] = mat("cloth", (0.8, 0.78, 0.72), 0.95); M["gold2"] = mat("gold2", (0.55, 0.4, 0.12), 0.5)
    box((0, -0.8, 0.1), (5.4, 2.0, 0.2), "stone"); box((0, 0, 0.9), (3.4, 1.0, 1.2), "stone"); box((0, -0.55, 0.9), (3.5, 0.1, 1.0), "cloth")
    box((0, 0.1, 1.9), (3.4, 0.7, 0.8), "wood"); box((0, -0.28, 1.9), (3.3, 0.05, 0.65), "gold2")
    box((0, 0.1, 4.0), (2.2, 0.7, 3.4), "wood"); box((0, -0.28, 4.0), (1.9, 0.05, 3.0), "gold2")
    for k in range(3): box((0, -0.32, 3.0 + k * 0.95), (1.5, 0.04, 0.8), ("blue", "red", "green")[k])
    for sx in (-1, 1):
        box((sx * 2.0, -0.25, 3.9), (1.7, 0.1, 3.0), "wood", (0, sx * 0.5, 0)); box((sx * 2.0, -0.33, 3.9), (1.4, 0.04, 2.6), "gold2", (0, sx * 0.5, 0))
        for r in range(2): box((sx * 2.05, -0.37, 3.3 + r * 1.2), (1.1, 0.04, 0.9), ("red", "ochre")[r], (0, sx * 0.5, 0))
    for sx in (-1, 0, 1): cyl((sx * 1.1, -0.1, 6.0), 0.12, 1.2, "gold", 6, r2=0.0)
    tri((-1.1, -0.1, 5.7), (1.1, -0.1, 5.7), (0, -0.1, 6.9), "gold2"); cyl((0, 0, 7.2), 0.08, 1.0, "gold", 6)
elif KIND == "altar_romanesque":   # a massive stone block on three steps and a great plain crucifix
    M["cloth"] = mat("cloth", (0.72, 0.7, 0.64), 0.95); M["wood3"] = mat("wood3", (0.09, 0.06, 0.04), 0.7, "px_planks", 1.0)
    for k in range(3): box((0, -0.3 - k * 0.5, 0.1 + k * 0.0), (4.6 - k * 0.0 + (2 - k) * 0.9, 1.4, 0.2 + (2 - k) * 0.0), "stone") if False else box((0, -0.3 - k * 0.55, 0.13 * (3 - k)), (4.4 + 0.9 * k, 1.2, 0.26 * (3 - k)), "stone")
    box((0, 0.1, 1.0), (2.8, 1.2, 1.4), "stone"); box((0, 0.1, 1.74), (3.0, 1.3, 0.12), "shaft"); box((0, -0.52, 1.0), (1.2, 0.04, 1.0), "cloth")
    box((0, 0.5, 4.0), (0.3, 0.18, 4.6), "wood3"); box((0, 0.5, 4.9), (2.2, 0.18, 0.3), "wood3")
    cyl((0, 0.38, 4.0), 0.5, 0.06, "stone", 12, (math.radians(90), 0, 0))
    for sx in (-1, 1): box((sx * 1.9, 0, 1.0), (0.12, 0.12, 2.0), "shaft"); cyl((sx * 1.9, 0, 2.1), 0.22, 0.12, "shaft", 8)

for o in [o for o in col.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT"); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    n = o.data.materials[0].name if o.data.materials else ""
    if n not in SCALE: continue
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=SCALE[n], scale_to_bounds=False, correct_aspect=False); bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB"); print("wrote", out)
