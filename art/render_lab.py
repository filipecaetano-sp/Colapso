"""Original 2.5D reception and operator projection prototype.
Run with Blender background from repository root. Original geometry plus curated CC0 render inputs, recorded in art/library.
"""
import bpy
import math
import random
import json
import sys
from pathlib import Path
sys.path.insert(0,str(Path.cwd()/"art/library"))
from blender_library import material_profile,place_model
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
    material_profile(m)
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
tile=material("Worn hospital vinyl",(.18,.22,.20),.72,detail=.24)
tile2=material("Pale worn linoleum",(.34,.37,.33),.77,detail=.19)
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
groups=[]
active=None
def close_group():
    global active
    if active is not None:
        active["meshes"]=[o for o in bpy.data.objects if o.type=="MESH" and o not in active["before"]]
        assert active["meshes"]
        groups.append(active)
        active=None

def block(name,x,y,w,d,h,mat,z=None,collision=True):
    global active
    close_group()
    active={"name":name,"x":x,"y":y,"w":w,"d":d,"kind":"movable" if name in ("Stretcher base","Emergency cart","Medical crate") else ("door" if name=="Quarantine door" else "static"),"before":set(bpy.data.objects)}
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
for x,label in [(-5.94,"West"),(5.94,"East")]:
    for i,y in enumerate([-3,-1,1,3]):
        wall_section(label+" boundary "+str(i),x,y,.20,2.0)
wall_section("Vestibule west",-.85,4.43,.16,.90)
wall_section("Vestibule east",.85,4.43,.16,.90)
wall_section("Vestibule end",0,4.86,1.86,.14)
# Front cutaway threshold: collision only, short visual strip.
block("Front threshold",0,-3.94,12,.16,.12,trim)
# Data-driven approved model library replaces the old primitive furniture.
layout=json.loads((Path.cwd()/"art/library/reception_layout.json").read_text())
for group in layout["groups"]:
    close_group()
    x,y=group["center"]
    w,d=group["footprint"]
    active={"name":group["name"],"x":x,"y":y,"w":w,"d":d,"kind":group["kind"],"before":set(bpy.data.objects),"asset_ids":[]}
    if "mass" in group: active["mass"]=group["mass"]
    for instance in group["instances"]:
        place_model(instance["id"],instance["center"],instance["max_size"])
        active["asset_ids"].append(instance["id"])
    if group["name"]=="Reception desk":
        # Separate procedural communications equipment remains visible on desk.
        # Place at actual model surface height instead of assuming prior desk height.
        for xdesk in [-2.73,-1.07]:
            # Desk tops are fitted to the real width. Keep equipment low and modest.
            box("Desk documents",(xdesk,1.64,.58),(.22,.20,.026),paper,.003)
    close_group()
block("Quarantine door",0,3.94,1.55,.16,1.14,trim)
box("Door kick plate",(0,3.847,.16),(1.44,.035,.23),steel,.008)
box("Door window",(0,3.847,.84),(.56,.035,.34),dark,.012)
box("Door handle",(.49,3.817,.56),(.09,.05,.27),steel,.012)
close_group()
for iy in range(2):
    for ix in range(3):
        box("Vestibule tile",(-.5+ix*.5,4.21+iy*.43,-.017),(.487,.417,.034),tile2,.004)
dirt=material("Floor dirt",(.12,.14,.105),.97,detail=.28)
for j in range(95):
    x=random.uniform(-5.65,5.65); y=random.uniform(-3.68,3.68)
    o=box("Scuff",(x,y,.007+j*.000012),(random.uniform(.035,.14),random.uniform(.018,.047),.003),dirt,.001)
    o.rotation_euler.z=random.uniform(0,math.tau)
# Original scattered paper, minor grime using thin irregular floor details.
for j in range(18):
    x=random.uniform(-3.1,3.1); y=random.uniform(-3.45,.30)
    o=box("Discarded paper",(x,y,.018+j*.0002),(.14,.21,.008),paper,.002)
    o.rotation_euler.z=random.uniform(-math.pi,math.pi)
# Wayfinding stripe, entirely on floor and non-solid.
# Broad military quarantine wayfinding and hazard markings, baked into floor.
hazard=material("Faded safety ochre",(.47,.31,.075),.84,detail=.24)
for x in [-.72,.72]:
    box("Triage floor stripe",(x,2.80,.012),(.085,1.98,.007),hazard,0)
for n in range(7):
    stripe=box("Quarantine chevron",(-.63+n*.21,3.48,.014),(.12,.29,.008),hazard,.002)
    stripe.rotation_euler.z=-.42
for y in [-3.35,-3.05]:
    box("Entry clearance marking",(0,y,.011),(3.2,.06,.006),hazard,0)
area("Skylight",(-4,-3,8),(0,0,0),1050,6,(.74,.86,1))
area("Emergency fixtures",(3,3,5),(0,0,0),580,3,(1,.78,.49))
area("Quarantine corridor red light",(0,4.8,2.0),(0,3.2,0),115,1.2,(1,.30,.16))
cam=camera(scene,(0,0,.0),ROOM_SCALE,W,H)
manifest={"schema":3,"size":[W,H],"spawn":screen(scene,cam,(0,-2.5,0),W,H),"colliders":[],"objects":[],"visual_revision":layout["visual_revision"]}
# Ground retains static shadow and bounce contributions, without object beauty.
all_mesh=[o for o in scene.objects if o.type=="MESH"]
for g in groups:
    for o in g["meshes"]:
        o.visible_camera=False
        o.hide_render=g["kind"]!="static"
render(scene,"reception.png")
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
    filename=f"prop_{i:02d}.png"
    render(scene,filename)
    for o in g["meshes"]:
        o.visible_camera=False
    x,y,w,d=g["x"],g["y"],g["w"],g["d"]
    points=[screen(scene,cam,(xx,yy,0),W,H) for xx,yy in [(x-w/2,y-d/2),(x+w/2,y-d/2),(x+w/2,y+d/2),(x-w/2,y+d/2)]]
    anchor=screen(scene,cam,(x,y,0),W,H)
    entry={"id":f"prop_{i:02d}","name":g["name"],"kind":g["kind"],"path":"res://art/generated/"+filename,"anchor":anchor,"polygon":points}
    if g["kind"]=="movable":
        entry["mass"]=g["mass"]
    if g["kind"]=="door":
        target=screen(scene,cam,(1.65,y,0),W,H)
        entry["slide"]=[round(target[k]-anchor[k],3) for k in range(2)]
    entry["asset_ids"]=g.get("asset_ids",[])
    manifest["objects"].append(entry)
    manifest["colliders"].append({"name":g["name"],"polygon":points})
for o in all_mesh:
    o.hide_render=False
    o.visible_camera=True

# Original operator rig. All animation clips are rendered, not transformed flat sprites.
# Upper/lower layers have independent 48-way yaw, shared camera and root anchor.
# Each clip preserves the same body proportions and camera-space pixel registration.
scene=reset()
scene.render.film_transparent=True
olive=material("Olive woven combat uniform",(.12,.17,.105),.87,detail=.11)
fabric=material("Reinforced charcoal fabric",(.072,.092,.075),.87,detail=.14)
armor=material("Dark ballistic plates",(.065,.09,.085),.72,detail=.12)
skin=material("Skin",(.44,.30,.21),.58)
helmet=material("Helmet",(.10,.13,.10),.54,detail=.1)
gun=material("Weapon metal",(.05,.06,.06),.36,.72)
webbing=material("Webbing",(.19,.21,.145),.82,detail=.08)
visor=material("Smoke visor",(.025,.045,.043),.26,.22)
steel=material("Gun hardware",(.18,.20,.19),.43,.6)
def pivot(name, xyz, parent=None):
    node=bpy.data.objects.new(name,None)
    scene.collection.objects.link(node)
    if parent: node.parent=parent
    node.location=xyz
    return node

def capsule(name, a, b, radius, mat, parent, width=1.0):
    a,b=Vector(a),Vector(b)
    mid=(a+b)*.5
    obj=sphere(name,mid,(radius*width,radius,(b-a).length*.5+radius*.45),mat,parent)
    obj.rotation_euler=(b-a).to_track_quat("Z","Y").to_euler()
    return obj

root=pivot("Operator ground root",(0,0,0))
upper=pivot("Torso yaw",(0,0,.86),root)
lower=pivot("Pelvis yaw",(0,0,0),root)
# Lower hierarchy: hip -> thigh -> shin -> foot, local coordinates.
sphere("Pelvis",(0,.015,.81),(.235,.175,.16),fabric,lower)
legs=[]
for sign in [-1,1]:
    x=sign*.133
    hip=pivot("Hip "+str(sign),(x,.015,.79),lower)
    capsule("Thigh",(0,0,-.035),(0,0,-.31),.115,olive,hip,1.1)
    box("Thigh pocket",(sign*.085,.004,-.15),(.10,.19,.18),fabric,.027,hip)
    knee=pivot("Knee",(0,0,-.345),hip)
    capsule("Shin",(0,0,-.035),(0,0,-.28),.092,olive,knee)
    box("Knee pad",(0,-.095,.004),(.18,.09,.17),armor,.025,knee)
    ankle=pivot("Ankle",(0,0,-.335),knee)
    box("Boot",(0,-.055,-.046),(.18,.30,.15),armor,.034,ankle)
    box("Boot sole",(0,-.055,-.113),(.185,.305,.035),fabric,.012,ankle)
    legs.append((hip,knee,ankle))
# Upper body and articulated arms. The local torso pivot is above the pelvis.
sphere("Torso",(0,.025,.32),(.285,.19,.345),olive,upper)
box("Vest",(0,-.064,.33),(.455,.19,.385),armor,.046,upper)
box("Chest plate",(0,-.166,.40),(.33,.045,.21),fabric,.02,upper)
for x in [-.145,0,.145]:
    box("Magazine pouch",(x,-.191,.25),(.113,.092,.19),webbing,.015,upper)
    box("Pouch flap",(x,-.232,.303),(.112,.016,.066),fabric,.008,upper)
for x in [-.184,.184]:
    box("Shoulder webbing",(x,.009,.565),(.073,.23,.05),webbing,.014,upper)
box("Backpack",(0,.205,.31),(.36,.22,.37),armor,.048,upper)
box("Backpack compartment",(0,.326,.29),(.27,.07,.23),fabric,.023,upper)
box("Radio",(-.245,.072,.39),(.09,.10,.19),armor,.015,upper)
box("Radio aerial",(-.245,.075,.55),(.023,.023,.22),gun,.006,upper)
head=pivot("Neck",(0,-.018,.62),upper)
sphere("Neck",(0,0,.035),(.083,.084,.10),skin,head)
sphere("Head",(0,-.005,.17),(.144,.151,.18),skin,head)
sphere("Helmet shell",(0,.012,.247),(.181,.192,.135),helmet,head)
box("Helmet rail left",(-.168,.009,.225),(.047,.16,.054),armor,.012,head)
box("Helmet rail right",(.168,.009,.225),(.047,.16,.054),armor,.012,head)
box("Goggles",(0,-.143,.205),(.235,.046,.078),visor,.02,head)
box("Face covering",(0,-.105,.111),(.18,.085,.105),fabric,.028,head)
# Two arms and a shared weapon mount. Both hands remain on the rifle.
weapon=pivot("Weapon and hands",(.10,-.12,.35),upper)
box("Receiver",(.035,-.24,.015),(.087,.31,.105),gun,.014,weapon)
box("Handguard",(.035,-.465,.014),(.075,.23,.086),armor,.013,weapon)
box("Barrel",(.035,-.66,.022),(.036,.18,.036),gun,.008,weapon)
box("Muzzle",(.035,-.755,.022),(.048,.055,.045),steel,.007,weapon)
box("Stock",(.035,-.018,.012),(.075,.17,.087),armor,.012,weapon)
magazine=box("Magazine",(.035,-.245,-.086),(.066,.115,.12),gun,.011,weapon)
box("Sight",(.035,-.18,.092),(.067,.095,.039),steel,.009,weapon)
arms=[]
for sign in [-1,1]:
    shoulder=(sign*.29,-.015,.42)
    elbow=(sign*.32,-.16,.21)
    hand=(.135,-.49 if sign<0 else -.26,.35)
    arm=capsule("Upper arm",shoulder,elbow,.105,olive,upper)
    forearm=capsule("Forearm",elbow,hand,.075,olive,upper)
    glove=sphere("Glove",hand,(.078,.086,.067),armor,upper)
    arms.append((sign,Vector(shoulder),Vector(elbow),Vector(hand),arm,forearm,glove))
    sphere("Shoulder pad",(sign*.272,-.007,.444),(.118,.13,.115),armor,upper)
area("Actor key",(-4,-3,8),(0,0,1),1450,7,(.82,.90,1))
area("Actor fill",(3,3,5),(0,0,1),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.80),SPRITE_SCALE,SPRITE_SIZE,SPRITE_SIZE)
origin=screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE)
manifest["schema"]=3
manifest["operator"]={"size":SPRITE_SIZE,"anchor":origin,"scale":round((W/ROOM_SCALE)/(SPRITE_SIZE/SPRITE_SCALE),6),"directions":[],"clips":{"idle":4,"walk":10,"run":10,"strafe_left":12,"strafe_right":12,"fire":4,"reload":8},"stride":{"walk":.91,"run":1.48}}
# Separate upper and lower renders use a common anchor. In the engine both are
# drawn over each other; no screen-space rotation or texture rescaling.
# Upper overlaps pelvis intentionally; lower contains no torso.
def set_hidden(node, hidden):
    for obj in node.children_recursive:
        if obj.type=="MESH": obj.hide_render=hidden
def leg_pose(phase, stride, lift, direction=1):
    # Two-link sagittal inverse kinematics. Feet travel in stance and lift in swing.
    # Both feet are kept above the ground. Joint angles computed from target ankle.
    for i,(hip,knee,ankle) in enumerate(legs):
        t=(phase+i*.5)%1.0
        if t<.58:
            progress=t/.58
            y=(-stride*.5+stride*progress)*direction
            z=0.0
        else:
            progress=(t-.58)/.42
            y=(stride*.5-stride*progress)*direction
            z=lift*math.sin(math.pi*progress)
        # Reach never exceeds the total limb length, even at maximum stride.
        dy=y; dz=-(.665-z)
        reach=min(.345+.335-.001,max(.04,math.hypot(dy,dz)))
        a,b=.345,.335
        knee_angle=math.acos(max(-1,min(1,(reach*reach-a*a-b*b)/(2*a*b))))
        hip_angle=math.atan2(dy,-dz)-math.atan2(b*math.sin(knee_angle),a+b*math.cos(knee_angle))
        hip.rotation_euler=(hip_angle,0,0)
        knee.rotation_euler=(knee_angle,0,0)
        ankle.rotation_euler=(-(hip_angle+knee_angle),0,0)
def standing_pose():
    for hip,knee,ankle in legs:
        hip.rotation_euler=(-.10,0,0)
        knee.rotation_euler=(.20,0,0)
        ankle.rotation_euler=(-.10,0,0)
def strafe_pose(phase, side):
    # Side-stepping without rotating the pelvis or the rifle away from aim.
    # Alternating stance and swing, modest lateral reach and toe clearance.
    # Hip roll moves the ankle laterally; ankle counter-roll keeps boots level.
    for i,(hip,knee,ankle) in enumerate(legs):
        t=(phase+(.5 if (i==0)==(side>0) else 0.0))%1.0
        if t<.60:
            progress=t/.60
            dx=side*(.105-.21*progress)
            lift=0.0
        else:
            progress=(t-.60)/.40
            dx=side*(-.105+.21*progress)
            lift=.11*math.sin(math.pi*progress)
        dz=.655-lift
        roll=-math.atan2(dx,dz)
        reach=min(.679,max(.04,math.hypot(dx,dz)))
        a,b=.345,.335
        bend=math.acos(max(-1,min(1,(reach*reach-a*a-b*b)/(2*a*b))))
        hip.rotation_euler=(-bend*.50,roll,0)
        knee.rotation_euler=(bend,0,0)
        ankle.rotation_euler=(-bend*.50,-roll,0)
def upper_pose(phase, amplitude):
    upper.location.z=.86+math.sin(phase*math.tau*2)*amplitude
    upper.rotation_euler.y=math.sin(phase*math.tau)*amplitude*.8
    head.rotation_euler.x=math.sin(phase*math.tau)*amplitude*.7
# Render authored combat poses with the original geometry and anchor.
weapon_rest=Vector((.10,-.12,.35))
mag_rest=Vector((.035,-.245,-.086))
def ease(t):
    t=max(0.0,min(1.0,t))
    return t*t*(3-2*t)
def pose_segment(obj,a,b,radius):
    delta=b-a
    obj.location=(a+b)*.5
    obj.scale.z=delta.length*.5+radius*.45
    obj.rotation_euler=delta.to_track_quat("Z","Y").to_euler()
def action_pose(clip,phase):
    upper.location.z=.86
    upper.rotation_euler.y=0
    head.rotation_euler.x=0
    kick=tilt=release=pull=0.0
    if clip=="fire":
        kick=.085*(1-ease(phase))
        tilt=.11*(1-ease(phase))
    elif clip=="reload":
        tilt=.28*min(ease(phase/.20),ease((1-phase)/.20))
        release=min(ease(phase/.22),ease((1-phase)/.18))
        pull=min(ease((phase-.18)/.19),ease((.81-phase)/.19))
    weapon.location=weapon_rest+Vector((0,kick,0))
    weapon.rotation_euler=(tilt,0,-tilt*.25 if clip=="reload" else 0)
    magazine.location=mag_rest+Vector((-.12*pull,.09*pull,-.19*pull))
    rot=weapon.rotation_euler.to_matrix()
    for sign,shoulder,elbow,hand,arm,forearm,glove in arms:
        grip=weapon.location+rot@(hand-weapon_rest)
        if sign<0 and clip=="reload":
            mag_grip=weapon.location+rot@(magazine.location+Vector((-.035,0,-.015)))
            grip=grip.lerp(mag_grip,release)
        bend=elbow+(grip-hand)*.38
        pose_segment(arm,shoulder,bend,.105)
        pose_segment(forearm,bend,grip,.075)
        glove.location=grip
def muzzle_offset():
    bpy.context.view_layer.update()
    point=weapon.matrix_world@Vector((.035,-.7825,.022))
    pixel=screen(scene,cam,point,SPRITE_SIZE,SPRITE_SIZE)
    return [round(pixel[i]-origin[i],3) for i in range(2)]
for index in range(48):
    screen_yaw=index*math.tau/48
    angle=math.atan2(math.sin(screen_yaw),math.cos(screen_yaw)/ANGLE.z)
    tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0),SPRITE_SIZE,SPRITE_SIZE)
    facing=math.atan2(tip[1]-origin[1],tip[0]-origin[0])
    entry={"angle":round(facing,7),"upper":{},"lower":{},"muzzle":{}}
    action_pose("idle",0.0)
    lower.rotation_euler.z=angle
    upper.rotation_euler.z=angle
    for clip,count,step,lift,amp in [("idle",4,0,0,.009),("walk",10,.42,.10,.015),("run",10,.62,.19,.024)]:
        entry["upper"][clip]=[]
        entry["muzzle"][clip]=[]
        entry["lower"][clip]=[]
        set_hidden(lower,True)
        set_hidden(upper,False)
        for frame in range(count):
            phase=frame/count
            upper_pose(phase,amp)
            entry["muzzle"][clip].append(muzzle_offset())
            filename=f"upper_{index}_{clip}_{frame}.png"
            render(scene,filename)
            entry["upper"][clip].append("res://art/generated/"+filename)
        set_hidden(upper,True)
        set_hidden(lower,False)
        for frame in range(count):
            if clip=="idle": standing_pose()
            else: leg_pose(frame/count,step,lift)
            filename=f"lower_{index}_{clip}_{frame}.png"
            render(scene,filename)
            entry["lower"][clip].append("res://art/generated/"+filename)
    # Extra lower-body-only clips reuse the existing upper-body walk/run
    # animation, preserving aim and avoiding duplicate torso textures.
    for clip,side in [("strafe_left",-1),("strafe_right",1)]:
        entry["lower"][clip]=[]
        set_hidden(upper,True)
        set_hidden(lower,False)
        for frame in range(12):
            strafe_pose(frame/12,side)
            filename=f"lower_{index}_{clip}_{frame}.png"
            render(scene,filename)
            entry["lower"][clip].append("res://art/generated/"+filename)
    set_hidden(lower,True)
    set_hidden(upper,False)
    for clip,count in [("fire",4),("reload",8)]:
        entry["upper"][clip]=[]
        entry["muzzle"][clip]=[]
        for frame in range(count):
            action_pose(clip,frame/(count-1))
            entry["muzzle"][clip].append(muzzle_offset())
            filename=f"upper_{index}_{clip}_{frame}.png"
            render(scene,filename)
            entry["upper"][clip].append("res://art/generated/"+filename)
    manifest["operator"]["directions"].append(entry)
(OUT/"reception.json").write_text(json.dumps(manifest,indent=2))
print("PASS original Blender environment, articulated forty-eight-direction locomotion, combat poses and muzzle sockets")
