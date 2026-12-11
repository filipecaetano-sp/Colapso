"""Independent original hospital triage room; same camera and pixel/world scale as reception."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
assert len(args)==1 and args[0] in ("security","generators"),args
ROOM=args[0]
OUT = Path.cwd() / "art" / (ROOM+"_generated")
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
random.seed(731 if ROOM=="security" else 733)
floor=material("Triage worn blue grey vinyl",(.22,.23,.20) if ROOM=="security" else (.20,.20,.18),.76,detail=.22)
alternate=material("Triage tile variation",(.31,.32,.27) if ROOM=="security" else (.28,.27,.23),.77,detail=.16)
grout=material("Seam dark",(.065,.075,.075),.93)
wall=material("Triage plaster",(.47,.53,.51),.85,detail=.18)
trim=material("Triage hospital teal",(.16,.22,.15) if ROOM=="security" else (.25,.21,.12),.67,detail=.11)
steel=material("Triage brushed steel",(.30,.34,.35),.42,.58,.10)
rubber=material("Triage black rubber",(.04,.045,.044),.91)
linen=material("Triage worn linen",(.53,.58,.51),.90,detail=.20)
sheet=material("Triage green blanket",(.20,.33,.28),.88,detail=.18)
glass=material("Triage monitor",(.026,.061,.065),.25,.12)
red=material("Triage warning red",(.46,.08,.055),.62)
yellow=material("Triage ochre marking",(.49,.34,.11),.78,detail=.20)
paper=material("Triage paper",(.64,.66,.58),.92)
box("Room base",(0,0,-.14),(16,12,.2),grout,0)
for iy in range(16):
    for ix in range(24):
        x,y=-5.75+ix*.5,-3.75+iy*.5
        box("Triage tile",(x,y,-.018),(.487,.487,.036),alternate if (ix*7+iy*3)%9==0 else floor,.003)
groups=[]
def group(name,x,y,w,d,kind,make,mass=None):
    before=set(bpy.data.objects)
    make()
    meshes=[o for o in bpy.data.objects if o.type=="MESH" and o not in before]
    assert meshes
    groups.append(dict(name=name,x=x,y=y,w=w,d=d,kind=kind,mass=mass,meshes=meshes))
def boundary(name,x,y,w,d,h=.92):
    def make():
        box(name,(x,y,h/2),(w,d,h),wall,.012)
        box(name+" skirting",(x,y,.11),(w+.015,d+.015,.17),trim,.006)
        box(name+" cap",(x,y,h),(w+.025,d+.025,.045),trim,.008)
    group(name,x,y,w,d,"static",make)
for y in (-2.95,-.95,1.05,3.05):
    for x,label in [(-5.94,"West"),(5.94,"East")]:
        boundary(label+str(y),x,y,.18,2.0)
boundary("North wall left",-3.4,3.94,5.2,.18)
boundary("North wall right",3.4,3.94,5.2,.18)
boundary("Sealed service door",0,3.94,1.6,.18,1.18)
boundary("South wall left",-3.4,-3.94,5.2,.18,.18)
boundary("South wall right",3.4,-3.94,5.2,.18,.18)
# South entry is sealed behind the operator (no backwards transition).
def sealed_entry():
    box("Entry bulkhead",(0,-3.94,.48),(1.6,.18,.96),trim,.018)
    box("Entry metal panel",(0,-3.82,.50),(1.35,.035,.72),steel,.012)
    box("Entry warning",(0,-3.79,.82),(.34,.02,.08),red,.004)
group("Sealed entrance",0,-3.94,1.6,.18,"static",sealed_entry)
# Same projected footprint pipeline; room-specific geometry and material palette.
copper=material("Oxidized copper",(.32,.17,.075),.46,.65,.16)
olive=material("Military olive",(.21,.25,.12),.68,.12,.18)
black=material("Equipment black",(.045,.055,.052),.67,.18,.12)
def cabinet(x,y):
    def make():
        box("Armory cabinet",(x,y,.87),(1.48,.78,1.74),olive,.035)
        for dx in (-.36,.36):
            box("Reinforced door",(x+dx,y-.41,.88),(.67,.075,1.58),steel,.02)
            for z in (.32,1.43):
                box("Door vent",(x+dx,y-.46,z),(.48,.025,.10),black,.006)
            box("Cabinet handle",(x+dx+.19,y-.47,.88),(.05,.10,.23),black,.01)
        box("Inventory marker",(x,y-.46,1.48),(.22,.02,.12),yellow,.004)
    group("Armory metal cabinet",x,y,1.52,.86,"static",make)
def crate(x,y):
    def make():
        box("Reinforced supply case",(x,y,.33),(1.0,.72,.66),olive,.045)
        box("Case lid",(x,y,.67),(1.06,.76,.12),black,.02)
        for dx in (-.35,.35):
            box("Case strap",(x+dx,y,.40),(.09,.75,.67),steel,.009)
            box("Latch",(x+dx,y-.39,.57),(.13,.06,.17),steel,.009)
    group("Supply crate",x,y,1.06,.78,"movable",make,12.0)
def generator(x,y,index):
    def make():
        box("Generator skid",(x,y,.13),(1.68,1.32,.26),black,.03)
        box("Generator casing",(x,y,.77),(1.55,1.18,1.20),olive,.055)
        for j in range(7):
            box("Cooling grille",(x-.55+j*.18,y-.61,.92),(.09,.035,.63),black,.004)
        box("Control panel",(x+.44,y-.64,.55),(.42,.055,.30),steel,.012)
        for j in range(3):
            sphere("Status indicator",(x+.32+j*.11,y-.68,.59),(.035,.025,.035),red if j==0 else yellow)
        for dx in (-.55,.55):
            box("Exhaust pipe",(x+dx,y+.36,1.50),(.18,.18,.52),copper,.025)
        box("Warning band",(x,y-.63,.24),(1.28,.025,.09),yellow,.004)
    group("Industrial generator "+str(index),x,y,1.72,1.36,"static",make)
def control(x,y):
    def make():
        box("Control pedestal",(x,y,.52),(1.68,.74,1.04),steel,.035)
        box("Control top",(x,y,1.09),(1.82,.88,.12),black,.026)
        for j in range(6):
            sphere("Control switch",(x-.6+j*.23,y-.12,1.17),(.06,.06,.035),red if j==0 else yellow)
        box("Panel display",(x,y+.22,1.18),(.68,.24,.10),glass,.012)
        box("Warning label",(x,y-.39,.64),(.46,.025,.18),yellow,.003)
    group("Generator control console" if ROOM=="generators" else "Security control desk",x,y,1.82,.88,"static",make)
if ROOM=="security":
    for x,y in [(-4.45,2.5),(-4.45,.6),(4.45,2.5),(4.45,.6)]:
        cabinet(x,y)
    control(-1.75,1.85)
    crate(2.2,-.65)
else:
    for i,(x,y) in enumerate([(-4.0,2.0),(-4.0,-.6),(4.0,2.0),(4.0,-.6)]):
        generator(x,y,i)
    control(0,1.75)
    crate(2.2,-1.1)
for x in (-1.42,1.42):
    box("Central clearance stripe",(x,-.35,.013),(.065,5.8,.006),yellow,.002)
for x in (-1.4,-.85,-.3,.25,.8,1.35):
    box("Entry warning stripe",(x,-3.40,.014),(.30,.065,.007),yellow,.001)
for n in range(65):
    x=random.uniform(-5.6,5.6); y=random.uniform(-3.6,3.6)
    o=box("Floor scuff",(x,y,.016+n*.00006),(random.uniform(.03,.11),random.uniform(.017,.04),.003),grout,.001)
    o.rotation_euler.z=random.uniform(0,math.tau)
for n in range(8):
    x=random.uniform(-2.2,2.2); y=random.uniform(.3,2.0)
    o=box("Discarded sheet",(x,y,.025+n*.0001),(.14,.19,.005),paper,.002)
    o.rotation_euler.z=random.uniform(0,math.tau)
area("Industrial ceiling light",(-3,-2,7),(0,0,0),1000,5.5,(.80,.90,1) if ROOM=="security" else (1,.81,.48))
area("Warm task light",(3,3,4.5),(0,1,0),620,3.2,(1,.81,.57))
area("Emergency light",(0,3.55,2.0),(0,2.5,0),90,1.4,(1,.28,.13))
cam=camera(scene,(0,0,0),ROOM_SCALE,W,H)
manifest={"schema":1,"room_id":ROOM,"size":[W,H],"spawn":screen(scene,cam,(0,-2.55,0),W,H),"visual_revision":ROOM+"_original_v1","objects":[]}
all_mesh=[o for o in scene.objects if o.type=="MESH"]
for g in groups:
    for o in g["meshes"]:
        o.visible_camera=False
        o.hide_render=g["kind"]!="static"
render(scene,ROOM+".png")
scene.render.film_transparent=True
for o in all_mesh:
    o.visible_camera=False
for i,g in enumerate(groups):
    for other in groups:
        for o in other["meshes"]:
            o.hide_render=other["kind"]!="static" and other is not g
    for o in g["meshes"]:
        o.visible_camera=True
        o.hide_render=False
    name=f"{ROOM}_prop_{i:02d}.png"
    render(scene,name)
    for o in g["meshes"]:
        o.visible_camera=False
    x,y,w,d=g["x"],g["y"],g["w"],g["d"]
    points=[screen(scene,cam,(xx,yy,0),W,H) for xx,yy in [(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]]
    entry={"id":f"{ROOM}_prop_{i:02d}","name":g["name"],"kind":g["kind"],"path":"res://art/"+ROOM+"_generated/"+name,"anchor":screen(scene,cam,(x,y,0),W,H),"polygon":points}
    if g["mass"] is not None:
        entry["mass"]=g["mass"]
    manifest["objects"].append(entry)
(OUT/(ROOM+".json")).write_text(json.dumps(manifest,indent=2))
print("PASS original",ROOM,"room",len(groups),"projected objects")
