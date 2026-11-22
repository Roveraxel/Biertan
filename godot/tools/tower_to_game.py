## Clock Tower for the game as a real 3D model: straightened, proportioned GLB -> decimated, small texture.
## python3 tower_to_game.py in.glb out.glb faces tex_px
import bpy, sys
src, dst, faces, tpx = sys.argv[-4], sys.argv[-3], int(sys.argv[-2]), int(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
o = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
bpy.context.view_layer.objects.active = o
m = o.modifiers.new("dec", "DECIMATE"); m.ratio = min(1.0, faces / max(1, len(o.data.polygons)))
bpy.ops.object.modifier_apply(modifier="dec")
for img in bpy.data.images:
    if img.size[0] > tpx: img.scale(tpx, tpx)
bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88)
print("faces", len(o.data.polygons))
