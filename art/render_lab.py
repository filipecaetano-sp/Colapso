"""Original 2.5D reception and operator projection prototype.
Run with Blender background from repository root. No external meshes or textures.
"""
import bpy
import math
import random
import json
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

OUT = Path.cwd() / "art" / "generated"
OUT.mkdir(parents=True, exist_ok=True)
random.seed(703)
W, H = 1600, 1040
ROOM_SCALE = 15.8
SPRITE_SIZE = 256
SPRITE_SCALE = 2.75
ANGLE = Vector((0, -8, 22)).normalized()

def reset():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = "OPENIMAGEDENOISE"
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.world.use_nodes = True
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value = (0.28,0.32,0.40,1)
    scene.world.node_tree.nodes.get("Background").inputs[1].default_value = 0.35
    return scene

def material(name, color, rough=.75, metallic=0.0, detail=.0):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color,1)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    shader = nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color,1)
    shader.inputs["Roughness"].default_value = rough
    shader.inputs["Metallic"].default_value = metallic
    if detail:
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 24
        noise.inputs["Detail"].default_value = 3
        ramp = nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color = tuple(c*.62 for c in color)+(1,)
        ramp.color_ramp.elements[1].color = tuple(min(1,c*1.25) for c in color)+(1,)
        links.new(noise.outputs["Fac"], ramp.inputs["Fac"])
        links.new(ramp.outputs["Color"], shader.inputs["Base Color"])
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = detail
        bump.inputs["Distance"].default_value = .045
        links.new(noise.outputs["Fac"], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return m

def box(name, location, size, mat, bevel=.025, parent=None):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    o = bpy.context.object
    o.name = name
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if mat: o.data.materials.append(mat)
    if bevel:
        mod = o.modifiers.new("Edge wear", "BEVEL")
        mod.width = bevel
        mod.segments = 2
        o.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    if parent: o.parent = parent
    return o

def sphere(name, location, size, mat, parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, location=location)
    o=bpy.context.object
    o.name=name
    o.scale=size
    o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    if parent: o.parent=parent
    return o

def area(name, pos, target, power, size, color):
    bpy.ops.object.light_add(type="AREA", location=pos)
    light=bpy.context.object
    light.name=name
    light.rotation_euler=(Vector(target)-light.location).to_track_quat("-Z","Y").to_euler()
    light.data.energy=power
    light.data.shape="DISK"
    light.data.size=size
    light.data.color=color

def camera(scene, target, scale, w, h):
    bpy.ops.object.camera_add(location=Vector(target)+ANGLE*22)
    cam=bpy.context.object
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type="ORTHO"
    cam.data.ortho_scale=scale
    scene.camera=cam
    scene.render.resolution_x=w
    scene.render.resolution_y=h
    bpy.context.view_layer.update()
    return cam

def screen(scene, cam, xyz, w, h):
    v=world_to_camera_view(scene,cam,Vector(xyz))
    return [round(v.x*w,3),round((1-v.y)*h,3)]

def render(scene, filename):
    scene.render.filepath=str(OUT/filename)
    bpy.ops.render.render(write_still=True)

scene=reset()
scene.render.film_transparent=False
tile=material("Worn hospital vinyl",(.27,.32,.30),.72,detail=.24)
tile2=material("Pale worn linoleum",(.39,.42,.37),.77,detail=.19)
grout=material("Dark grout",(.055,.065,.059),.93)
wall=material("Aged painted plaster",(.54,.58,.52),.82,detail=.22)
trim=material("Muted teal paint",(.075,.18,.18),.65,detail=.1)
steel=material("Brushed steel",(.27,.31,.33),.34,.65,.1)
rubber=material("Black rubber",(.035,.041,.043),.92)
seat=material("Worn vinyl upholstery",(.095,.16,.14),.75,detail=.12)
wood=material("Scuffed laminate",(.33,.24,.15),.65,detail=.17)
paper=material("Paper",(.72,.70,.59),.92)
dark=material("Monitor glass",(.025,.047,.05),.23,.15)
cloth=material("Hospital fabric",(.38,.46,.43),.86,detail=.12)
red=material("Emergency red",(.43,.06,.045),.55)
box("Ground", (0,0,-.13),(16,12,.20),grout,0)
for iy in range(16):
    for ix in range(24):
        x=-5.75+ix*.5
        y=-3.75+iy*.5
        box("Vinyl tile",(x,y,-.017),(.487,.487,.034),tile2 if (ix+iy)%5==0 else tile,.004)
obstacles=[]
def block(name,x,y,w,d,h,mat,z=None,collision=True):
    box(name,(x,y,h/2 if z is None else z),(w,d,h),mat)
    if collision:
        obstacles.append((name,x,y,w,d))
def wall_section(name,x,y,w,d):
    block(name,x,y,w,d,.95,wall)
    box(name+" skirting",(x,y,.11),(w+.015,d+.015,.18),trim,.008)
    box(name+" cap",(x,y,.965),(w+.025,d+.025,.04),trim,.009)

# Cutaway back wall with access to the future corridor. Lateral walls.
wall_section("North wall west",-3.4,3.94,5.2,.20)
wall_section("North wall east",3.4,3.94,5.2,.20)
wall_section("West boundary",-5.94,0,.20,8.0)
wall_section("East boundary",5.94,0,.20,8.0)
# Front cutaway threshold: collision only, short visual strip.
block("Front threshold",0,-3.94,12,.16,.12,trim)
# Reception counter with integrated volumes; collision matches body.
block("Reception desk",-1.9,1.65,3.35,.82,.92,wood)
box("Counter top",(-1.9,1.65,.98),(3.47,.94,.12),tile2)
box("Desk front band",(-1.9,1.21,.58),(3.30,.06,.32),trim,.01)
for x in [-2.9,-1.35]:
    box("Monitor stand",(x,1.69,1.08),(.18,.19,.14),steel)
    box("Monitor",(x,1.74,1.28),(.44,.12,.33),dark)
    box("Keyboard",(x,1.45,1.052),(.32,.14,.035),rubber,.008)
    box("Documents",(x+.42,1.44,1.052),(.22,.30,.024),paper,.003)
# Waiting chairs: independent mesh pieces; one bench collision.
for y in [-2.55,-.85]:
    block("Waiting bench",4.6,y,1.95,.73,.42,steel)
    for j in range(3):
        x=3.98+j*.62
        box("Seat cushion",(x,y,.50),(.55,.61,.15),seat,.065)
        box("Backrest",(x,y+.29,.79),(.55,.14,.48),seat,.055)
        for xx in [x-.29,x+.29]:
            box("Armrest",(xx,y,.77),(.055,.50,.065),steel,.018)
# Triage stretcher, mattress, wheels and rails.
block("Stretcher base",-4.45,-1.2,1.92,.82,.30,steel)
box("Stretcher mattress",(-4.45,-1.2,.68),(1.91,.76,.19),cloth,.07)
for x in [-5.12,-3.78]:
    for y in [-1.47,-.93]:
        sphere("Caster",(x,y,.18),(.13,.13,.13),rubber)
        box("Leg",(x,y,.40),(.06,.06,.47),steel)
for y in [-1.63,-.77]:
    box("Safety rail",(-4.45,y,.88),(1.68,.05,.05),steel,.02)
# Medical supply cart and cabinet.
block("Supply cabinet",4.75,2.98,1.48,.64,1.12,steel)
for z in [.30,.69]:
    box("Drawer", (4.75,2.63,z),(1.36,.08,.33),wall,.01)
    box("Handle",(4.75,2.55,z),(.32,.065,.055),rubber,.01)
block("Emergency cart",-4.72,2.55,.70,.66,.88,red)
for z in [.25,.48,.71]:
    box("Cart drawer",(-4.72,2.20,z),(.62,.055,.15),steel,.008)
# Original scattered paper, minor grime using thin irregular floor details.
for j in range(18):
    x=random.uniform(-3.1,3.1); y=random.uniform(-3.45,.30)
    o=box("Discarded paper",(x,y,.012),(.14,.21,.008),paper,.001)
    o.rotation_euler.z=random.uniform(-math.pi,math.pi)
# Wayfinding stripe, entirely on floor and non-solid.
for x in [-.72,.72]:
    box("Triage floor stripe",(x,2.80,.008),(.045,1.98,.006),trim,0)
area("Skylight",(-4,-3,8),(0,0,0),1450,7,(.82,.90,1))
area("Emergency fixtures",(3,3,5),(0,0,0),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.0),ROOM_SCALE,W,H)
manifest={"schema":1,"size":[W,H],"spawn":screen(scene,cam,(0,-2.5,0),W,H),"colliders":[]}
# Project the exact ground footprint of every solid mesh into 2D.
for name,x,y,w,d in obstacles:
    points=[screen(scene,cam,(xx,yy,0),W,H) for xx,yy in [(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]]
    manifest["colliders"].append({"name":name,"polygon":points})
# Close the corridor opening only for this laboratory slice.
manifest["colliders"].append({"name":"Prototype boundary north","polygon":[screen(scene,cam,(x,y,0),W,H) for x,y in [(-.85,3.84),(.85,3.84),(.85,4.04),(-.85,4.04)]]})
render(scene,"reception.png")

# New procedural operator; static directional poses, not an animation rig yet.
scene=reset()
scene.render.film_transparent=True
olive=material("Olive combat fabric",(.12,.17,.105),.87,detail=.11)
armor=material("Dark ballistic plates",(.065,.09,.085),.72,detail=.12)
skin=material("Skin",(.44,.30,.21),.58)
helmet=material("Helmet",(.10,.13,.10),.54,detail=.1)
gun=material("Weapon metal",(.05,.06,.06),.36,.72)
root=bpy.data.objects.new("Omega operator",None)
scene.collection.objects.link(root)
for x in [-.14,.14]:
    box("Boot",(x,-.025,.105),(.21,.32,.20),armor,.042,root)
    sphere("Trouser leg",(x,.025,.46),(.125,.14,.33),olive,root)
    box("Knee pad",(x,-.11,.50),(.20,.12,.20),armor,.03,root)
sphere("Hips",(0,.015,.83),(.25,.18,.20),olive,root)
sphere("Torso",(0,.025,1.17),(.31,.20,.38),olive,root)
box("Vest",(0,-.055,1.23),(.48,.20,.43),armor,.05,root)
for x in [-.15,0,.15]:
    box("Magazine pouch",(x,-.185,1.18),(.12,.095,.22),olive,.016,root)
box("Pack",(0,.22,1.25),(.40,.24,.43),armor,.055,root)
sphere("Head",(0,-.02,1.66),(.155,.165,.20),skin,root)
sphere("Helmet",(0,.01,1.75),(.192,.20,.15),helmet,root)
for x in [-.32,.32]:
    sphere("Upper arm",(x,-.03,1.25),(.115,.13,.23),olive,root)
    sphere("Forearm",(x*.65,-.24,1.20),(.09,.21,.10),olive,root)
    sphere("Glove",(x*.58,-.41,1.20),(.082,.09,.075),armor,root)
box("Rifle receiver",(.16,-.42,1.22),(.09,.36,.13),gun,.018,root)
box("Rifle barrel",(.16,-.72,1.23),(.053,.30,.055),gun,.01,root)
box("Rifle stock",(.16,-.17,1.22),(.08,.16,.12),armor,.016,root)
area("Actor key",(-4,-3,8),(0,0,1),1450,7,(.82,.90,1))
area("Actor fill",(3,3,5),(0,0,1),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.80),SPRITE_SCALE,SPRITE_SIZE,SPRITE_SIZE)
manifest["operator"]={"size":SPRITE_SIZE,"anchor":screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE),"scale":round((W/ROOM_SCALE)/(SPRITE_SIZE/SPRITE_SCALE),6),"directions":[]}
# In this camera the unrotated model points toward the bottom of the image.
# Map exact screen-space facing to each rendered texture using projected muzzle.
origin=screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE)
for index in range(8):
    angle=index*math.tau/8
    root.rotation_euler.z=angle
    bpy.context.view_layer.update()
    tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0),SPRITE_SIZE,SPRITE_SIZE)
    facing=math.atan2(tip[1]-origin[1],tip[0]-origin[0])
    filename=f"operator_{index}.png"
    render(scene,filename)
    manifest["operator"]["directions"].append({"path":"res://art/generated/"+filename,"angle":round(facing,7)})
(OUT/"reception.json").write_text(json.dumps(manifest,indent=2))
print("PASS original Blender environment, eight operator directions and spatial manifest")
