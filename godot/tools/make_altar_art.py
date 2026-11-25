# Builds the Biertan altar from the pixel-art painting: textured panels at three depths over a dark timber back, with the stepped dais and mensa in front.
import bpy, sys, math
out = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
TEX = "/tmp/ci/altar_px.png"
img = bpy.data.images.load(TEX); img.colorspace_settings.name = "sRGB"
W, H = 7.0, 7.0 * 288 / 450
def mat(name, rgb, tex=None, rough=0.9):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Roughness"].default_value = rough
    if tex:
        t = m.node_tree.nodes.new("ShaderNodeTexImage"); t.image = tex; t.interpolation = "Closest"
        m.node_tree.links.new(t.outputs["Color"], b.inputs["Base Color"])
    else: b.inputs["Base Color"].default_value = (*rgb, 1)
    return m
tm = mat("altar_art", (1, 1, 1), img)
wood = mat("wood_d", (0.05, 0.03, 0.02))
def quad(x0, x1, z0, z1, y, u0, u1, v0, v1, m):
    me = bpy.data.meshes.new("q"); me.from_pydata([(x0, y, z0), (x1, y, z0), (x1, y, z1), (x0, y, z1)], [], [(0, 1, 2, 3)])
    uv = me.uv_layers.new(); 
    for l, (u, v) in zip(me.polygons[0].loop_indices, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]): uv.data[l].uv = (u, v)
    o = bpy.data.objects.new("q", me); bpy.context.scene.collection.objects.link(o); me.materials.append(m)
def box(cx, cy, cz, sx, sy, sz, m):
    bpy.ops.mesh.primitive_cube_add(location=(cx, cy, cz)); o = bpy.context.active_object
    o.scale = (sx / 2, sy / 2, sz / 2); o.data.materials.append(m)
# image fractions: wings x 0..0.185 & 0.815..1; centre 0.35..0.68 (in the 900px crop); dais from v<0.18
# main plane (front face looks toward -Y in Blender = +Z in glTF)
quad(-W/2, W/2, 0, H, 0.0, 0, 1, 0, 1, tm)
# lift the central crucifixion panel and the two outer saint panels toward the viewer for depth
for (a, b, d) in ((0.325, 0.705, -0.14), (0.0, 0.2, -0.08), (0.8, 1.0, -0.08)):
    x0 = -W/2 + a * W; x1 = -W/2 + b * W
    quad(x0, x1, H*0.2, H*0.93, d, a, b, 0.2, 0.93, tm)
    box((x0 + x1) / 2, d / 2, (H*0.2 + H*0.93) / 2 - 0.0, x1 - x0, abs(d), H*0.73, wood)
box(0, 0.25, 0.05, W, 0.5, 0.1, wood)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB"); print("wrote", out)
