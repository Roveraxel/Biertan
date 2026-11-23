import bpy, sys, math, mathutils
from PIL import Image, ImageFilter
import numpy as np
glb, out, yaw = sys.argv[-3], sys.argv[-2], float(sys.argv[-1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
objs=[o for o in bpy.context.scene.objects if o.type=="MESH"]
mn=mathutils.Vector((1e9,)*3); mx=mathutils.Vector((-1e9,)*3)
for o in objs:
    for v in o.bound_box:
        w=o.matrix_world@mathutils.Vector(v)
        for i in range(3): mn[i]=min(mn[i],w[i]); mx[i]=max(mx[i],w[i])
c=(mn+mx)/2; size=max(mx-mn)
cam=bpy.data.cameras.new("c"); cam.type="ORTHO"; cam.ortho_scale=size*1.25
co=bpy.data.objects.new("c",cam); bpy.context.scene.collection.objects.link(co); bpy.context.scene.camera=co
pitch=math.radians(52); y=math.radians(yaw); d=size*3
co.location=c+mathutils.Vector((math.sin(y)*math.sin(pitch)*d,-math.cos(y)*math.sin(pitch)*d,math.cos(pitch)*d))
co.rotation_euler=(pitch,0,y)
sun=bpy.data.lights.new("s","SUN"); sun.energy=3.0
so=bpy.data.objects.new("s",sun); so.rotation_euler=(math.radians(50),0,math.radians(yaw-40)); bpy.context.scene.collection.objects.link(so)
bpy.context.scene.world=bpy.data.worlds.new("w"); bpy.context.scene.world.use_nodes=True
bpy.context.scene.world.node_tree.nodes["Background"].inputs[1].default_value=0.9
sc=bpy.context.scene; sc.render.film_transparent=True; sc.render.resolution_x=sc.render.resolution_y=int(__import__("os").environ.get("RENDER_RES", "768"))
sc.render.engine="BLENDER_EEVEE"; sc.render.filepath="/tmp/r/raw.png"
bpy.ops.render.render(write_still=True)
im=Image.open("/tmp/r/raw.png").convert("RGBA"); im=im.crop(im.getbbox())
import os
S=int(os.environ.get("SPRITE_W", "150"))   # sprite width in pixels; big landmarks (the Clock Tower) want more
k=S/max(im.size); im=im.resize((max(1,int(im.width*k)),max(1,int(im.height*k))),Image.BOX)
if os.environ.get("PIXEL"):   # pixel-art look: a limited per-sprite palette, crisp pixels
    from PIL import ImageEnhance
    rgbim=ImageEnhance.Contrast(im.convert("RGB")).enhance(1.15); alpha=im.getchannel("A")
    rgbim=rgbim.quantize(colors=int(os.environ["PIXEL"]),method=Image.MEDIANCUT,dither=Image.NONE).convert("RGB")
    im=rgbim.convert("RGBA"); im.putalpha(alpha)
a=np.array(im); al=(a[...,3]>100); a[...,3]=al*255
# posterise lightly and add a dark outline
rgb=a[...,:3].astype(float); q=int(os.environ.get("POSTER", "20")); rgb=np.round(rgb/q)*q; a[...,:3]=np.clip(rgb,0,255).astype(np.uint8)
from scipy import ndimage as ndi
edge=ndi.binary_dilation(al)&~al
a2=np.zeros((a.shape[0]+2,a.shape[1]+2,4),np.uint8); a2[1:-1,1:-1]=a
e2=np.pad(edge,1); e3=ndi.binary_dilation(np.pad(al,1))&~np.pad(al,1)
a2[e3]=(30,22,20,255)
Image.fromarray(a2).save(out)
