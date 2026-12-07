"""Render a licensed glTF model to a real top-down sprite; Blender build script."""
import bpy,sys,math
from mathutils import Vector
model,output=sys.argv[sys.argv.index("--")+1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=model)
scene=bpy.context.scene
meshes=[o for o in scene.objects if o.type=="MESH"]
if not meshes: raise RuntimeError("No renderable model")
def bounds():
    pts=[o.matrix_world@Vector(p) for o in meshes for p in o.bound_box]
    return Vector(tuple(min(p[i] for p in pts) for i in range(3))),Vector(tuple(max(p[i] for p in pts) for i in range(3)))
lo,hi=bounds()
# Camera directly overhead; align the longer axis horizontally using camera roll.
center=(lo+hi)*0.5
ext=hi-lo
span=max(ext.x,ext.y,ext.z,0.01)
bpy.ops.object.camera_add(location=center+Vector((0,0,span*3)))
cam=bpy.context.object
# Slight oblique top-down view reveals real model depth. Keep the long
# horizontal axis aligned and frame the projected mesh, including tall props.
roll=math.pi/2 if ext.y>ext.x else 0
offset=Vector((0,-0.36,1)) if ext.x>=ext.y else Vector((0.36,0,1))
cam.location=center+offset.normalized()*span*3
cam.rotation_euler=(center-cam.location).to_track_quat("-Z","Y").to_euler()
cam.rotation_euler.rotate_axis("Z",roll)
bpy.context.view_layer.update()
projected=[cam.matrix_world.inverted()@(o.matrix_world@Vector(p)) for o in meshes for p in o.bound_box]
cam.data.type="ORTHO"
cam.data.ortho_scale=max(max(p.x for p in projected)-min(p.x for p in projected),max(p.y for p in projected)-min(p.y for p in projected))*1.12
cam.data.clip_end=span*20
scene.camera=cam
def light(offset,power,size,color):
    bpy.ops.object.light_add(type="AREA",location=center+Vector(offset)*span)
    obj=bpy.context.object
    obj.rotation_euler=(center-obj.location).to_track_quat("-Z","Y").to_euler()
    obj.data.energy=power*span*span
    obj.data.shape="DISK"
    obj.data.size=span*size
    obj.data.color=color
light((-1.2,-1.4,2.5),850,2.0,(1,.93,.82))
light((1.5,.6,1.8),420,2.8,(.8,.9,1))
light((-.4,2.0,1.7),240,1.6,(.95,1,.9))
scene.world=bpy.data.worlds.new("Ambient")
scene.world.use_nodes=True
scene.world.node_tree.nodes["Background"].inputs[0].default_value=(.24,.27,.25,1)
scene.world.node_tree.nodes["Background"].inputs[1].default_value=.45
scene.render.engine="CYCLES"
scene.cycles.device="CPU"
scene.cycles.samples=24
scene.cycles.use_denoising=True
scene.render.resolution_x=1024
scene.render.resolution_y=1024
scene.render.resolution_percentage=100
scene.render.film_transparent=True
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGBA"
scene.render.filepath=output
bpy.ops.render.render(write_still=True)
