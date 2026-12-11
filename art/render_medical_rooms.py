"""Original ward and research lab. Isolated production pipeline preserves approved room caches."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
assert len(args)==1 and args[0] in ("ward","laboratory"),args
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
random.seed(827 if ROOM=="ward" else 829)
floor=material("Medical worn blue grey vinyl",(.24,.29,.30) if ROOM=="ward" else (.18,.23,.24),.76,detail=.22)
alternate=material("Medical tile variation",(.34,.39,.38) if ROOM=="ward" else (.28,.35,.34),.77,detail=.16)
grout=material("Seam dark",(.065,.075,.075),.93)
wall=material("Medical plaster",(.47,.53,.51),.85,detail=.18)
trim=material("Medical hospital teal",(.16,.28,.30) if ROOM=="ward" else (.12,.23,.22),.67,detail=.11)
steel=material("Medical brushed steel",(.30,.34,.35),.42,.58,.10)
rubber=material("Medical black rubber",(.04,.045,.044),.91)
linen=material("Medical worn linen",(.53,.58,.51),.90,detail=.20)
sheet=material("Medical green blanket",(.20,.33,.28),.88,detail=.18)
glass=material("Medical monitor",(.026,.061,.065),.25,.12)
red=material("Medical warning red",(.46,.08,.055),.62)
yellow=material("Medical ochre marking",(.49,.34,.11),.78,detail=.20)
paper=material("Medical paper",(.64,.66,.58),.92)
box("Room base",(0,0,-.14),(16,12,.2),grout,0)
for iy in range(16):
    for ix in range(24):
        x,y=-5.75+ix*.5,-3.75+iy*.5
        box("Medical tile",(x,y,-.018),(.487,.487,.036),alternate if (ix*7+iy*3)%9==0 else floor,.003)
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
# Original props: hospital beds, IV stands and instruments vs analytical workstations.
blue=material("Faded blue hospital upholstery",(.13,.29,.37),.84,detail=.14)
white=material("Ceramic enamel",(.68,.72,.69),.44,.08,.10)
black=material("Instrument housing",(.045,.065,.069),.65,.18,.10)
green=material("Sample liquid",(.16,.48,.35),.31,.05)
def bed(x,y,index):
    def make():
        for dx in (-.48,.48):
            for dy in (-.85,.85):
                box("Bed leg",(x+dx,y+dy,.23),(.09,.09,.45),steel,.015)
                sphere("Caster",(x+dx,y+dy,.10),(.085,.085,.085),rubber)
        box("Steel bed frame",(x,y,.46),(1.18,2.06,.16),steel,.035)
        box("Mattress",(x,y,.64),(1.08,1.96,.26),linen,.075)
        box("Pillow",(x,y+.65,.81),(.80,.42,.14),white,.065)
        box("Folded blanket",(x,y-.26,.81),(1.03,1.06,.13),blue,.035)
        for dx in (-.57,.57):
            box("Guard rail",(x+dx,y,.86),(.045,1.22,.07),steel,.008)
            for dy in (-.48,.48):
                box("Rail support",(x+dx,y+dy,.73),(.05,.05,.26),steel,.006)
        box("Headboard",(x,y+.99,.78),(1.18,.07,.72),white,.025)
        box("Footboard",(x,y-.99,.61),(1.18,.08,.38),blue,.025)
    group("Ward bed "+str(index),x,y,1.22,2.12,"static",make)
def trolley(x,y):
    def make():
        for z in (.30,.65,.98):
            box("Medical tray",(x,y,z),(.78,.57,.07),steel,.025)
        for dx in (-.33,.33):
            for dy in (-.23,.23):
                box("Cart post",(x+dx,y+dy,.55),(.055,.055,.94),steel,.008)
                sphere("Caster",(x+dx,y+dy,.10),(.07,.07,.07),rubber)
        for j in range(3):
            box("Sterile package",(x-.23+j*.22,y,.1+ .98),(.15,.29,.11),white,.012)
    group("Medical supply trolley",x,y,.82,.61,"movable",make,8.0)
def cabinet(x,y,ward):
    def make():
        box("Storage cabinet",(x,y,.83),(1.35,.72,1.66),white,.035)
        for dx in (-.33,.33):
            box("Cabinet door",(x+dx,y-.38,.88),(.62,.055,1.37),blue if ward else steel,.018)
            box("Handle",(x+dx+.17,y-.42,.88),(.055,.065,.21),black,.009)
        box("Status label",(x,y-.42,1.49),(.30,.025,.10),red,.003)
    group("Medical cabinet" if ward else "Specimen storage cabinet",x,y,1.40,.80,"static",make)
def bench(x,y,index):
    def make():
        box("Workbench base",(x,y,.45),(1.85,.85,.9),white,.035)
        box("Chemical resistant top",(x,y,.95),(1.96,.94,.12),black,.025)
        for dx in (-.46,.46):
            box("Drawer",(x+dx,y-.45,.52),(.83,.05,.30),steel,.012)
            box("Drawer handle",(x+dx,y-.49,.54),(.24,.04,.045),black,.006)
        if index%2==0:
            box("Analyzer",(x-.42,y,1.26),(.76,.57,.51),white,.035)
            box("Analyzer display",(x-.42,y-.31,1.34),(.45,.035,.21),glass,.009)
            for j in range(4):
                sphere("Indicator",(x-.65+j*.14,y-.34,1.13),(.035,.025,.035),green)
        else:
            box("Microscope base",(x-.43,y,1.05),(.54,.51,.08),steel,.025)
            box("Microscope arm",(x-.43,y+.16,1.32),(.14,.17,.49),white,.025)
            box("Optical head",(x-.43,y,1.52),(.32,.39,.15),black,.02)
            box("Slide stage",(x-.43,y-.09,1.25),(.29,.24,.045),black,.006)
        box("Sample rack",(x+.48,y,1.06),(.55,.32,.12),steel,.014)
        for j in range(4):
            box("Sample vial",(x+.27+j*.14,y,1.23),(.075,.075,.24),green,.018)
            box("Vial cap",(x+.27+j*.14,y,1.37),(.09,.09,.05),white,.007)
    group("Research workstation "+str(index),x,y,2.0,.98,"static",make)
def evidence(x,y):
    def make():
        box("Evidence console pedestal",(x,y,.50),(1.35,.67,1.0),steel,.025)
        box("Desk",(x,y,1.03),(1.52,.82,.12),black,.025)
        box("Terminal screen",(x,y+.18,1.40),(.89,.12,.53),black,.025)
        box("Display",(x,y+.10,1.40),(.77,.04,.40),glass,.012)
        box("Keyboard",(x,y-.15,1.12),(.55,.23,.045),white,.008)
        for j in range(5):
            box("Status LED",(x-.25+j*.12,y+.07,1.20),(.045,.025,.035),green,.003)
        box("Evidence drive",(x+.53,y-.09,1.14),(.13,.22,.065),red,.008)
    group("Evidence terminal",x,y,1.56,.86,"static",make)
if ROOM=="ward":
    for i,(x,y) in enumerate([(-4.15,2.35),(-4.15,-.65),(4.15,2.35),(4.15,-.65)]):
        bed(x,y,i)
    cabinet(-1.9,2.7,True)
    trolley(2.0,-1.25)
else:
    for i,(x,y) in enumerate([(-4.25,2.35),(-4.25,.10),(4.25,2.35),(4.25,.10)]):
        bench(x,y,i)
    evidence(0,1.9)
    cabinet(2.1,-1.3,False)
for x in (-1.42,1.42):
    box("Central clearance stripe",(x,-.35,.013),(.065,5.8,.006),blue,.002)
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
area("Industrial ceiling light",(-3,-2,7),(0,0,0),1000,5.5,(.83,.94,1) if ROOM=="ward" else (.67,.89,1))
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
