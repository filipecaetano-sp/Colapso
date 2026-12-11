"""Independent original hospital pharmacy room; same camera and pixel/world scale as reception."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

OUT = Path.cwd() / "art" / "pharmacy_generated"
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
random.seed(3017)
floor=material("Pharmacy worn blue grey vinyl",(.23,.29,.22),.76,detail=.22)
alternate=material("Pharmacy tile variation",(.33,.36,.28),.77,detail=.16)
grout=material("Seam dark",(.065,.075,.075),.93)
wall=material("Pharmacy plaster",(.57,.58,.48),.85,detail=.18)
trim=material("Pharmacy hospital teal",(.14,.24,.18),.67,detail=.11)
steel=material("Pharmacy brushed steel",(.30,.34,.35),.42,.58,.10)
rubber=material("Pharmacy black rubber",(.04,.045,.044),.91)
linen=material("Pharmacy worn linen",(.53,.58,.51),.90,detail=.20)
sheet=material("Pharmacy green blanket",(.20,.33,.28),.88,detail=.18)
glass=material("Pharmacy monitor",(.026,.061,.065),.25,.12)
red=material("Pharmacy warning red",(.46,.08,.055),.62)
yellow=material("Pharmacy ochre marking",(.49,.34,.11),.78,detail=.20)
paper=material("Pharmacy paper",(.64,.66,.58),.92)
box("Room base",(0,0,-.14),(16,12,.2),grout,0)
for iy in range(16):
    for ix in range(24):
        x,y=-5.75+ix*.5,-3.75+iy*.5
        box("Pharmacy tile",(x,y,-.018),(.487,.487,.036),alternate if (ix*7+iy*3)%9==0 else floor,.003)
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
# Pharmacy shelves with bottles, cartons, drawer fronts and separate footprints.
carton_colors=[paper,linen,sheet,red,yellow]
def shelf(x,y,index):
    def make():
        box("Storage cabinet backing",(x,y+.36,.87),(1.56,.08,1.68),trim,.014)
        for dx in (-.75,.75):
            box("Metal cabinet upright",(x+dx,y,.87),(.075,.75,1.68),steel,.009)
        for level in range(4):
            z=.14+level*.45
            box("Cabinet shelf",(x,y,z),(1.56,.74,.07),steel,.012)
            for i in range(5):
                if (i+level+index)%7==0:
                    continue
                px=x-.58+i*.27
                mat=carton_colors[(i+level+index)%len(carton_colors)]
                if (i+index)%3==0:
                    sphere("Medicine bottle",(px,y-.1,z+.15),(.075,.075,.13),mat)
                    box("Bottle cap",(px,y-.1,z+.275),(.12,.12,.035),steel,.008)
                else:
                    box("Medicine package",(px,y-.1,z+.13),(.20,.24,.19),mat,.006)
                    box("Package label",(px,y-.23,z+.135),(.14,.008,.075),paper,.001)
        box("Cabinet top",(x,y,1.79),(1.59,.78,.06),trim,.012)
    group("Pharmacy storage shelves",x,y,1.62,.82,"static",make)
for i,(x,y) in enumerate([(-4.55,2.7),(-4.55,.8),(4.55,2.7),(4.55,.8)]):
    shelf(x,y,i)
def station():
    x,y=0,2.85
    box("Dispensing counter",(x,y,.42),(2.35,.8,.84),trim,.04)
    box("Countertop",(x,y,.87),(2.48,.92,.11),steel,.035)
    for i in range(4):
        box("Drawer front",(x-.72+i*.48,y-.407,.35),(.43,.035,.46),linen,.009)
        box("Drawer handle",(x-.72+i*.48,y-.435,.47),(.18,.04,.04),steel,.008)
    box("Medical case",(x+.57,y,.995),(.46,.33,.16),red,.025)
    box("Case horizontal marking",(x+.57,y,1.079),(.22,.065,.007),paper,.001)
    box("Case vertical marking",(x+.57,y,1.080),(.065,.22,.007),paper,.001)
    box("Computer screen",(x-.63,y,1.15),(.55,.14,.39),glass,.023)
    box("Computer foot",(x-.63,y,.97),(.32,.23,.07),steel,.008)
group("Pharmacy dispensing counter",0,2.85,2.48,.92,"static",station)
def cart():
    x,y=2.1,-.65
    for z in (.19,.59,.94):
        box("Supply trolley tray",(x,y,z),(.78,.52,.065),steel,.015)
    for dx in (-.34,.34):
        for dy in (-.20,.20):
            box("Trolley upright",(x+dx,y+dy,.52),(.05,.05,.88),steel,.006)
            sphere("Wheel",(x+dx,y+dy,.075),(.08,.08,.07),rubber)
    for i in range(3):
        box("Supply package",(x-.23+i*.22,y,1.03),(.19,.24,.13),carton_colors[i],.009)
group("Pharmacy medical cart",2.1,-.65,.82,.58,"movable",cart,9.0)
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
area("Greenish fluorescent ceiling light",(-3,-2,7),(0,0,0),1050,5.5,(.84,1,.85))
area("Warm dispensary light",(3,3,4.5),(0,1,0),680,3.2,(1,.87,.65))
area("Emergency light",(0,3.55,2.0),(0,2.5,0),90,1.4,(1,.28,.13))
cam=camera(scene,(0,0,0),ROOM_SCALE,W,H)
manifest={"schema":1,"room_id":"pharmacy","size":[W,H],"spawn":screen(scene,cam,(0,-2.55,0),W,H),"visual_revision":"pharmacy_original_v1","objects":[]}
all_mesh=[o for o in scene.objects if o.type=="MESH"]
for g in groups:
    for o in g["meshes"]:
        o.visible_camera=False
        o.hide_render=g["kind"]!="static"
render(scene,"pharmacy.png")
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
    name=f"pharmacy_prop_{i:02d}.png"
    render(scene,name)
    for o in g["meshes"]:
        o.visible_camera=False
    x,y,w,d=g["x"],g["y"],g["w"],g["d"]
    points=[screen(scene,cam,(xx,yy,0),W,H) for xx,yy in [(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]]
    entry={"id":f"pharmacy_prop_{i:02d}","name":g["name"],"kind":g["kind"],"path":"res://art/pharmacy_generated/"+name,"anchor":screen(scene,cam,(x,y,0),W,H),"polygon":points}
    if g["mass"] is not None:
        entry["mass"]=g["mass"]
    manifest["objects"].append(entry)
(OUT/"pharmacy.json").write_text(json.dumps(manifest,indent=2))
print("PASS original pharmacy room",len(groups),"projected objects")
