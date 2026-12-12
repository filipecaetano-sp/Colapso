"""Isolated Blender proof of the original and revised tactical operator."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
sys.path.insert(0,str(Path.cwd()/"art"))
from operator_pose_v2 import foot, joint_angles, body as tactical_body
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

OUT = Path.cwd() / "build" / "operator-preview"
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
        mod.segments = 3
        o.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
    if parent: o.parent = parent
    return o

def sphere(name, location, size, mat, parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32, ring_count=24, location=location)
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

# Original operator rig. All animation clips are rendered, not transformed flat sprites.
# Upper/lower layers have independent 48-way yaw, shared camera and root anchor.
# Each clip preserves the same body proportions and camera-space pixel registration.
scene=reset()
scene.render.film_transparent=True
variant=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "revised"
assert variant in ("original","revised","production")
revised=variant!="original"
if variant=="production":
    OUT=Path.cwd()/"art"/"operator_v2_generated"
    OUT.mkdir(parents=True,exist_ok=True)
olive=material("Olive woven combat uniform",(.31,.27,.18) if revised else (.12,.17,.105),.87,detail=.20 if revised else .11)
fabric=material("Reinforced charcoal fabric",(.085,.096,.085) if revised else (.072,.092,.075),.87,detail=.19 if revised else .14)
armor=material("Dark ballistic plates",(.12,.145,.12) if revised else (.065,.09,.085),.72,detail=.16 if revised else .12)
skin=material("Skin",(.44,.30,.21),.58)
helmet=material("Helmet",(.32,.29,.19),.64,detail=.20)
camouflage=material("Field camouflage",(.19,.23,.14),.88,detail=.23)
patch=material("Unit identification",(.48,.40,.23),.80,detail=.08)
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
sphere("Pelvis",(0,.015,.81),(.218,.16,.13) if revised else (.235,.175,.16),fabric,lower)
if revised:
    box("Load-bearing belt",(0,.015,.83),(.44,.31,.065),webbing,.035,lower)
    box("Belt buckle",(0,-.15,.83),(.087,.03,.057),steel,.009,lower)
    for sx in (-1,1):
        box("Belt pouch",(sx*.205,.025,.77),(.11,.17,.16),fabric,.024,lower)
legs=[]
for sign in [-1,1]:
    x=sign*(.145 if revised else .133)
    hip=pivot("Hip "+str(sign),(x,.015,.79),lower)
    capsule("Thigh",(0,0,-.035),(0,0,-.31),.101 if revised else .115,olive,hip,1.06 if revised else 1.1)
    box("Thigh pocket",(sign*.085,.004,-.15),(.10,.19,.18),fabric,.027,hip)
    if revised:
        box("Cargo flap",(sign*.13,-.005,-.095),(.035,.17,.055),webbing,.008,hip)
        box("Thigh seam",(sign*.079,.087,-.185),(.018,.025,.235),fabric,.005,hip)
    knee=pivot("Knee",(0,0,-.345),hip)
    capsule("Shin",(0,0,-.035),(0,0,-.28),.092,olive,knee)
    box("Knee pad",(0,-.095,.004),(.18,.09,.17),armor,.025,knee)
    if revised:
        for z in (-.06,.055):
            box("Knee strap",(0,.015,z),(.19,.19,.035),webbing,.01,knee)
        box("Knee shell",(0,-.142,.005),(.125,.032,.104),fabric,.025,knee)
    ankle=pivot("Ankle",(0,0,-.335),knee)
    box("Boot",(0,-.055,-.046),(.18,.30,.15),armor,.034,ankle)
    box("Boot sole",(0,-.055,-.113),(.185,.305,.035),fabric,.012,ankle)
    if revised:
        for n in range(4):
            box("Boot tread",(0,-.15+n*.065,-.127),(.174,.042,.022),rubber if "rubber" in globals() else fabric,.005,ankle)
        for z in (-.01,.03):
            box("Boot closure",(0,-.105,z),(.12,.035,.014),webbing,.004,ankle)
    for j in range(3):
        box("Reinforced fabric folds",(sign*.068,.083,-.075-j*.067),(.07,.038,.023),camouflage,.009,hip)
    legs.append((hip,knee,ankle))
# Upper body and articulated arms. The local torso pivot is above the pelvis.
sphere("Torso",(0,.025,.32),(.263,.177,.326) if revised else (.285,.19,.345),olive,upper)
box("Vest",(0,-.064,.33),(.432,.175,.365) if revised else (.455,.19,.385),armor,.046,upper)
if revised:
    for sx in (-1,1):
        box("Cummerbund",(sx*.225,.012,.275),(.105,.29,.15),fabric,.025,upper)
    for z in (.24,.30,.36):
        box("MOLLE row",(0,-.171,z),(.36,.018,.031),webbing,.006,upper)
box("Chest plate",(0,-.166,.40),(.33,.045,.21),fabric,.02,upper)
for x in (-.16,.16):
    box("Shoulder armor panel",(x,.025,.54),(.12,.25,.072),camouflage,.026,upper)
box("Unit identification patch",(0,-.204,.456),(.16,.024,.048),patch,.007,upper)
for j in range(3):
    box("Chest webbing seam",(0,.132,.22+j*.09),(.31,.022,.024),webbing,.005,upper)
for x in [-.145,0,.145]:
    box("Magazine pouch",(x,-.191,.25),(.113,.092,.19),webbing,.015,upper)
    box("Pouch flap",(x,-.232,.303),(.112,.016,.066),fabric,.008,upper)
for x in [-.184,.184]:
    box("Shoulder webbing",(x,.009,.565),(.073,.23,.05),webbing,.014,upper)
box("Backpack",(0,.205,.31),(.36,.22,.37),armor,.048,upper)
box("Backpack compartment",(0,.326,.29),(.27,.07,.23),fabric,.023,upper)
box("Radio",(-.245,.072,.39),(.09,.10,.19),armor,.015,upper)
box("Radio aerial",(-.245,.075,.55),(.023,.023,.22),gun,.006,upper)
if revised:
    for sx in (-1,1):
        box("Pack shoulder strap",(sx*.137,.036,.55),(.057,.25,.065),fabric,.016,upper)
        box("Pack compression strap",(sx*.11,.334,.30),(.037,.026,.27),webbing,.006,upper)
    box("Trauma pouch",(.14,.28,.15),(.14,.13,.115),webbing,.023,upper)
head=pivot("Neck",(0,-.018,.62),upper)
sphere("Neck",(0,0,.035),(.083,.084,.10),skin,head)
sphere("Head",(0,-.005,.17),(.118,.129,.161) if revised else (.144,.151,.18),skin,head)
sphere("Helmet shell",(0,.012,.247),(.158,.172,.125) if revised else (.181,.192,.135),helmet,head)
box("Helmet rail left",(-.168,.009,.225),(.047,.16,.054),armor,.012,head)
box("Helmet rail right",(.168,.009,.225),(.047,.16,.054),armor,.012,head)
box("Goggles",(0,-.143,.205),(.235,.046,.078),visor,.02,head)
box("Face covering",(0,-.105,.111),(.18,.085,.105),fabric,.028,head)
if revised:
    box("Helmet mount",(0,-.151,.285),(.071,.043,.064),armor,.009,head)
    for sx in (-1,1):
        sphere("Ear protection",(sx*.141,.013,.155),(.039,.061,.073),fabric,head)
    box("Helmet rear strap",(0,.156,.19),(.125,.021,.045),webbing,.008,head)
    for sx in (-1,1):
        box("Helmet side panel",(sx*.135,.058,.235),(.049,.105,.065),camouflage,.014,head)
    box("Helmet top identification",(0,.046,.365),(.082,.090,.018),patch,.009,head)
# Two arms and a shared weapon mount. Both hands remain on the rifle.
weapon=pivot("Weapon and hands",(.10,-.12,.35),upper)
box("Receiver",(.035,-.24,.015),(.087,.31,.105),gun,.014,weapon)
box("Handguard",(.035,-.465,.014),(.075,.23,.086),armor,.013,weapon)
box("Barrel",(.035,-.66,.022),(.036,.18,.036),gun,.008,weapon)
box("Muzzle",(.035,-.755,.022),(.048,.055,.045),steel,.007,weapon)
box("Stock",(.035,-.018,.012),(.075,.17,.087),armor,.012,weapon)
magazine=box("Magazine",(.035,-.245,-.086),(.066,.115,.12),gun,.011,weapon)
box("Sight",(.035,-.18,.092),(.067,.095,.039),steel,.009,weapon)
if revised:
    box("Optic housing",(.035,-.205,.132),(.072,.118,.065),armor,.013,weapon)
    box("Optic glass",(.035,-.269,.132),(.048,.013,.043),visor,.005,weapon)
    for n in range(7):
        box("Rail slot",(.035,-.31-n*.045,.067),(.075,.018,.019),steel,.003,weapon)
    box("Grip",(.035,-.195,-.096),(.062,.085,.135),armor,.012,weapon)
    box("Stock cheek rest",(.035,.022,.048),(.081,.15,.032),fabric,.007,weapon)
arms=[]
for sign in [-1,1]:
    shoulder=(sign*.29,-.015,.42)
    elbow=(sign*.32,-.16,.21)
    hand=(.135,-.49 if sign<0 else -.26,.35)
    arm=capsule("Upper arm",shoulder,elbow,.105,olive,upper)
    forearm=capsule("Forearm",elbow,hand,.075,olive,upper)
    glove=sphere("Glove",hand,(.078,.086,.067),armor,upper)
    arms.append((sign,Vector(shoulder),Vector(elbow),Vector(hand),arm,forearm,glove))
    # Attached details follow the arm segments via their own parent transform.
    # Avoid separate stationary elbow pads that would float during action poses.
    sphere("Shoulder pad",(sign*.272,-.007,.444),(.097,.113,.105) if revised else (.118,.13,.115),armor,upper)
area("Actor key",(-4,-3,8),(0,0,1),1450,7,(.82,.90,1))
area("Actor fill",(3,3,5),(0,0,1),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.80),SPRITE_SCALE,SPRITE_SIZE,SPRITE_SIZE)
origin=screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE)
manifest={}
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

# Revised pose preview: existing projected camera and anchor, true body hierarchy.
def revised_pose(clip,phase,side=1):
    action_pose("idle",0.)
    if clip=="idle":
        standing_pose()
        for hip,knee,ankle in legs:
            hip.rotation_euler=(-.20,0,0)
            knee.rotation_euler=(.38,0,0)
            ankle.rotation_euler=(-.18,0,0)
        z,lean,roll,_=tactical_body("idle",phase)
    elif clip in ("fire","reload"):
        standing_pose()
        action_pose(clip,phase)
        z,lean,roll,_=tactical_body("idle",phase)
    else:
        z,lean,roll,_=tactical_body(clip,phase)
        for i,(hip,knee,ankle) in enumerate(legs):
            y,h=foot(clip,phase,i)
            if clip=="strafe":
                a,k,f=joint_angles(0,h)
                lateral=math.atan2(y*side,.64-h)
                hip.rotation_euler=(a,-lateral,0)
                knee.rotation_euler=(k,0,0)
                ankle.rotation_euler=(f,lateral,0)
            else:
                a,k,f=joint_angles(y,h)
                hip.rotation_euler=(a,0,0)
                knee.rotation_euler=(k,0,0)
                ankle.rotation_euler=(f,0,0)
    upper.location.z=z
    upper.rotation_euler.x=lean
    upper.rotation_euler.y=roll
    head.rotation_euler.x=-lean*.55

def original_pose(clip,phase):
    action_pose("idle",0.)
    upper.rotation_euler.x=0.
    if clip=="idle":
        standing_pose()
        upper_pose(phase,.009)
    elif clip=="strafe":
        strafe_pose(phase,1)
        upper_pose(phase,.015)
    elif clip in ("fire","reload"):
        standing_pose()
        action_pose(clip,phase)
    else:
        leg_pose(phase,.62 if clip=="run" else .42,.19 if clip=="run" else .10,-1 if clip=="backpedal" else 1)
        upper_pose(phase,.024 if clip=="run" else .015)


# Production keeps the existing manifest contract, independent upper/lower yaw,
# native 256px frames and muzzle sockets. Only the new actor is rendered.
assert variant=="production"
manifest["operator"]["visual_revision"]="military_v2"
manifest["operator"]["skin_revision"]="field_soldier_v3"
bpy.context.view_layer.update()
mesh_polygons=sum(len(obj.data.polygons) for obj in scene.objects if obj.type=="MESH")
manifest["operator"]["source_mesh_polygons"]=mesh_polygons
assert mesh_polygons>=10000,mesh_polygons
print("Military skin V3 source polygons:",mesh_polygons)
for index in range(48):
    yaw=index*math.tau/48
    angle=math.atan2(math.sin(yaw),math.cos(yaw)/ANGLE.z)
    tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0),SPRITE_SIZE,SPRITE_SIZE)
    facing=math.atan2(tip[1]-origin[1],tip[0]-origin[0])
    entry={"angle":round(facing,7),"upper":{},"lower":{},"muzzle":{}}
    for layer,clips in (("upper",("idle","walk","run","fire","reload")),("lower",("idle","walk","run","strafe_left","strafe_right"))):
        set_hidden(lower,layer!="lower")
        set_hidden(upper,layer!="upper")
        for clip in clips:
            count=manifest["operator"]["clips"][clip]
            entry[layer][clip]=[]
            if layer=="upper":
                entry["muzzle"][clip]=[]
            for frame in range(count):
                phase=frame/(count-1) if clip in ("fire","reload") else frame/count
                lower.rotation_euler.z=angle
                upper.rotation_euler.z=angle
                revised_pose("strafe" if clip.startswith("strafe") else clip,phase,-1 if clip=="strafe_left" else 1)
                if layer=="upper":
                    entry["muzzle"][clip].append(muzzle_offset())
                filename=f"military_v2_{layer}_{index}_{clip}_{frame}.png"
                render(scene,filename)
                entry[layer][clip].append("res://art/operator_v2_generated/"+filename)
    manifest["operator"]["directions"].append(entry)
(OUT/"operator.json").write_text(json.dumps(manifest["operator"],indent=2))
print("PASS military V2 production render, 48 directions and independent combat layers")
