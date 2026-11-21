## Clock Tower: keep Meshy's detailed roof, but take the lean out of it and make it taller.
## Every thin height slice above the gallery is shifted so its middle sits over the tower's middle (a lean is a
## slice-by-slice drift sideways), then the roof and the body are stretched upward.
## python3 straighten_tower.py in.glb out.glb roof_stretch body_stretch
import bpy, sys, mathutils
import numpy as np
src, dst, k, kb = sys.argv[-4], sys.argv[-3], float(sys.argv[-2]), float(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
mw = o.matrix_world; inv = mw.inverted()
V = np.array([list(mw @ v.co) for v in o.data.vertices])
z = V[:, 2]; zmin, zmax = z.min(), z.max(); H = zmax - zmin
cut = zmin + 0.55 * H
body = V[z < cut - 0.02 * H]
cx, cy = (body[:, 0].min() + body[:, 0].max()) / 2, (body[:, 1].min() + body[:, 1].max()) / 2
up = z >= cut
# drift of each slice's middle (bounding-box centre is steadier than the mean on a lumpy roof), smoothed
nb = 40
edges = np.linspace(cut, zmax, nb + 1)
mids = []; offs = []
for i in range(nb):
    s = V[(z >= edges[i]) & (z < edges[i + 1])]
    if len(s) < 20: continue
    mids.append((edges[i] + edges[i + 1]) / 2)
    offs.append([(s[:, 0].min() + s[:, 0].max()) / 2 - cx, (s[:, 1].min() + s[:, 1].max()) / 2 - cy])
mids = np.array(mids); offs = np.array(offs)
kern = np.ones(5) / 5
offs = np.stack([np.convolve(np.pad(offs[:, j], 2, mode="edge"), kern, "valid") for j in range(2)], 1)
f = np.clip((z[up] - cut) / (0.06 * H), 0, 1)   # ease in just above the gallery so the join stays clean
V[up, 0] -= np.interp(z[up], mids, offs[:, 0]) * f
V[up, 1] -= np.interp(z[up], mids, offs[:, 1]) * f
cut2 = zmin + (cut - zmin) * kb   # the stone body: taller and slimmer, as the real tower (30 m body on a 12 m base)
V[~up, 2] = zmin + (z[~up] - zmin) * kb
V[up, 2] = cut2 + (z[up] - cut) * k
for i, v in enumerate(o.data.vertices): v.co = inv @ mathutils.Vector(V[i])
print("max drift fixed", np.abs(offs).max(), "cut", cut)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB")
