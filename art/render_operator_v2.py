"""Isolated Blender proof of the original and revised tactical operator."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
sys.path.insert(0,str(Path.cwd()/"art"))
from operator_pose_v2 import foot, joint_angles, body as tactical_body, smoke_frames, LAYER_CLIPS, CLIP_COUNTS, frame_phase, carry_amount
from actor_mesh import shell, limb, TORSO, HEAD, LIMB
from operator_geometry import boot_geometry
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
# All-new heavy response operator: original tapered mesh topology, separate
# load-bearing vest, full face shield, angular helmet and tactical carbine.
olive=material("Faded field olive cloth",(.135,.185,.085),.94,detail=.26)
fabric=material("Reinforced ranger green cloth",(.075,.104,.052),.91,detail=.22)
armor=material("Coyote brown ballistic nylon",(.28,.205,.105),.81,detail=.16)
helmet=material("Weathered olive helmet",(.20,.235,.12),.69,detail=.17)
boot_leather=material("Dark brown boot leather",(.075,.049,.029),.83,detail=.16)
skin=material("Weathered warm skin",(.36,.22,.145),.86,detail=.09)
gun=material("Anodized dark receiver",(.034,.039,.042),.38,.72)
steel=material("Gun hardware",(.16,.18,.17),.43,.7)
webbing=material("Worn khaki webbing",(.36,.29,.17),.91,detail=.17)
visor=material("Smoked protective eyewear",(.042,.063,.067),.29,.18)
mark=material("Muted sand identification",(.43,.37,.23),.87,detail=.12)
rubber=material("Black sole",(.025,.027,.030),.94,detail=.16)
def pivot(name,xyz,parent=None):
    node=bpy.data.objects.new(name,None)
    scene.collection.objects.link(node)
    if parent: node.parent=parent
    node.location=xyz
    return node
def shaped_boot(name, sign, component, mat, parent):
    vertices, faces = boot_geometry(sign, component)
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(obj)
    obj.parent=parent
    obj.data.materials.append(mat)
    for poly in mesh.polygons:
        poly.use_smooth=len(poly.vertices)==4
    return obj

root=pivot("Ground anchor",(0,0,0))
upper=pivot("Independent aim",(0,0,.86),root)
lower=pivot("Independent gait",(0,0,0),root)
shell("Armored pelvis",(0,.015,.80),(.245,.172,.16),TORSO,fabric,lower)
box("Utility harness",(0,.015,.83),(.49,.34,.07),webbing,.023,lower)
box("Buckle",(0,-.17,.83),(.11,.033,.065),steel,.01,lower)
legs=[]
for sign in (-1,1):
    hip=pivot("Hip "+str(sign),(sign*.158,.015,.79),lower)
    limb("Tapered combat trousers",(0,0,-.015),(0,0,-.32),.108,olive,hip,1.04)
    shell("Rounded cargo pocket",(sign*.093,.008,-.14),(.045,.083,.093),TORSO,fabric,hip,48)
    shell("Thigh reinforcement",(0,-.080,-.13),(.075,.025,.105),TORSO,fabric,hip,48)
    knee=pivot("Knee",(0,0,-.345),hip)
    limb("Tapered trouser calf",(0,0,-.025),(0,0,-.29),.086,olive,knee)
    shell("Contoured knee pad",(0,-.078,-.004),(.083,.043,.080),HEAD,fabric,knee,48)
    ankle=pivot("Ankle",(0,0,-.335),knee)
    # Rounded asymmetric toe, narrow heel and arch, curved leather vamp.
    shaped_boot("Anatomical rubber outsole",sign,"sole",rubber,ankle)
    shaped_boot("Anatomical leather vamp",sign,"upper",boot_leather,ankle)
    shell("Fitted boot shaft",(0,.005,.049),(.066,.071,.104),LIMB,boot_leather,ankle,48)
    for j in range(4):
        y=-.105+j*.022
        shell("Recessed boot lace",(0,y,-.006+j*.011),(.045,.008,.006),HEAD,webbing,ankle,24)
    legs.append((hip,knee,ankle))
shell("Athletic tapered torso",(0,.018,.31),(.267,.160,.33),TORSO,olive,upper)
shell("Contoured ballistic carrier",(0,-.074,.335),(.231,.129,.235),TORSO,armor,upper,64)
shell("Flexible chest panel",(0,-.183,.423),(.175,.030,.084),TORSO,webbing,upper,48)
for x in (-.16,0,.16):
    shell("Curved magazine pouch",(x*.87,-.195,.245),(.057,.045,.090),TORSO,webbing,upper,48)
    box("Retention strap",(x*.87,-.234,.275),(.083,.014,.022),fabric,.006,upper)
for sign in (-1,1):
    shell("Rounded shoulder sleeve",(sign*.257,.005,.455),(.099,.105,.105),HEAD,olive,upper,64)
    shell("Fabric shoulder patch",(sign*.29,-.006,.520),(.046,.064,.013),HEAD,mark,upper,32)
    shell("Side carrier pouch",(sign*.204,.026,.30),(.052,.105,.104),TORSO,armor,upper,48)
    shell("Flexible shoulder strap",(sign*.147,.032,.548),(.049,.121,.031),TORSO,webbing,upper,48)
shell("Rounded compact patrol pack",(0,.195,.34),(.165,.105,.204),TORSO,fabric,upper,64)
shell("Curved exterior pack pocket",(0,.282,.285),(.131,.042,.104),TORSO,armor,upper,48)
for x in (-.095,.095): shell("Pack compression strap",(x,.28,.34),(.020,.027,.156),TORSO,webbing,upper,32)
shell("Pack identification",(0,.289,.429),(.070,.014,.025),HEAD,mark,upper,32)
box("Radio",(-.265,.13,.39),(.094,.11,.19),armor,.015,upper)
box("Antenna",(-.265,.13,.56),(.022,.022,.23),gun,.005,upper)
head=pivot("Neck",(0,-.018,.62),upper)
shell("Neck protection",(0,0,.055),(.10,.095,.10),LIMB,fabric,head)
shell("Human head",(0,-.012,.154),(.112,.121,.150),HEAD,skin,head,64)
shell("Rounded military helmet dome",(0,.010,.238),(.145,.163,.137),HEAD,helmet,head,96)
shell("Curved helmet brow",(0,-.099,.226),(.125,.058,.026),HEAD,helmet,head,48)
for sign in (-1,1):
    shell("Protective goggle lens",(sign*.052,-.122,.181),(.054,.029,.035),HEAD,visor,head,48)
    shell("Low profile ear protection",(sign*.116,.022,.157),(.033,.053,.060),HEAD,fabric,head,48)
    limb("Chin strap",(sign*.108,-.012,.165),(sign*.040,-.085,.055),.012,webbing,head,1.,24)
shell("Goggle bridge",(0,-.144,.180),(.017,.012,.012),HEAD,fabric,head,32)
shell("Helmet fabric panel",(0,.019,.344),(.051,.073,.013),HEAD,fabric,head,48)
weapon=pivot("Carbine and articulated hands",(.10,-.12,.35),upper)
box("Receiver",(.035,-.24,.015),(.105,.33,.12),gun,.018,weapon)
box("Ventilated handguard",(.035,-.485,.014),(.098,.25,.103),armor,.012,weapon)
box("Barrel",(.035,-.665,.022),(.04,.17,.04),gun,.009,weapon)
box("Muzzle",(.035,-.755,.022),(.065,.055,.053),steel,.008,weapon)
box("Adjustable stock",(.035,-.013,.012),(.088,.18,.105),armor,.016,weapon)
magazine=box("Curved magazine",(.035,-.245,-.086),(.078,.125,.14),gun,.017,weapon)
box("Optic mount",(.035,-.18,.092),(.086,.12,.049),steel,.012,weapon)
box("Optic body",(.035,-.205,.143),(.092,.132,.075),armor,.019,weapon)
box("Optic lens",(.035,-.278,.143),(.06,.016,.05),visor,.005,weapon)
for i in range(6): box("Rail notch",(.035,-.32-i*.041,.075),(.093,.017,.018),steel,.003,weapon)
arms=[]
for sign in (-1,1):
    shoulder=(sign*.30,-.015,.42)
    elbow=(sign*.34,-.16,.21)
    hand=(.135,-.49 if sign<0 else -.26,.35)
    arm=limb("Articulated upper arm",shoulder,elbow,.094,olive,upper)
    forearm=limb("Reinforced forearm",elbow,hand,.071,fabric,upper)
    glove=shell("Fitted tactical glove",hand,(.055,.067,.048),HEAD,boot_leather,upper,48)
    arms.append((sign,Vector(shoulder),Vector(elbow),Vector(hand),arm,forearm,glove))
area("Actor key",(-4,-3,8),(0,0,1),1450,7,(.82,.90,1))
area("Actor fill",(3,3,5),(0,0,1),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.80),SPRITE_SCALE,SPRITE_SIZE,SPRITE_SIZE)
origin=screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE)
manifest={}
manifest["operator"]={"size":SPRITE_SIZE,"anchor":origin,"scale":round((W/ROOM_SCALE)/(SPRITE_SIZE/SPRITE_SCALE),6),"directions":[],"clips":dict(CLIP_COUNTS),"stride":{"walk":.91,"run":1.48}}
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
    carry=carry_amount(clip,phase)
    sway=math.sin(phase*math.tau) if clip.startswith("carry_") else 0.0
    weapon.location=weapon_rest+Vector((-.07*carry,.10*carry+kick,-.045*carry))
    weapon.rotation_euler=(tilt+carry*(.82+.055*sway),.08*carry,-.42*carry-(tilt*.25 if clip=="reload" else 0))
    magazine.location=mag_rest+Vector((-.12*pull,.09*pull,-.19*pull))
    rot=weapon.rotation_euler.to_matrix()
    for sign,shoulder,elbow,hand,arm,forearm,glove in arms:
        grip=weapon.location+rot@(hand-weapon_rest)
        if sign<0 and clip=="reload":
            mag_grip=weapon.location+rot@(magazine.location+Vector((-.035,0,-.015)))
            grip=grip.lerp(mag_grip,release)
        bend=elbow+(grip-hand)*.38
        pose_segment(arm,shoulder,bend,.094)
        pose_segment(forearm,bend,grip,.071)
        glove.location=grip
def muzzle_offset():
    bpy.context.view_layer.update()
    point=weapon.matrix_world@Vector((.035,-.7825,.022))
    pixel=screen(scene,cam,point,SPRITE_SIZE,SPRITE_SIZE)
    return [round(pixel[i]-origin[i],3) for i in range(2)]

# Revised pose preview: existing projected camera and anchor, true body hierarchy.
def revised_pose(clip,phase,side=1):
    posture=clip
    gait=clip.removeprefix("carry_") if clip.startswith("carry_") else ("idle" if clip=="raise" else clip)
    action_pose(posture,phase)
    clip=gait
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
manifest["operator"]["skin_revision"]="ranger_anatomical_v5"
manifest["operator"]["boot_profile"]="asymmetric_rounded_v1"
bpy.context.view_layer.update()
mesh_polygons=sum(len(obj.data.polygons) for obj in scene.objects if obj.type=="MESH")
manifest["operator"]["source_mesh_polygons"]=mesh_polygons
assert mesh_polygons>=10000,mesh_polygons
print("Ranger V5 source polygons:",mesh_polygons)
smoke="--smoke" in sys.argv
resume="--resume-smoke" in sys.argv
for index in range(48):
    if smoke and index%12!=0:
        continue
    yaw=index*math.tau/48
    angle=math.atan2(math.sin(yaw),math.cos(yaw)/ANGLE.z)
    tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0),SPRITE_SIZE,SPRITE_SIZE)
    facing=math.atan2(tip[1]-origin[1],tip[0]-origin[0])
    entry={"angle":round(facing,7),"upper":{},"lower":{},"muzzle":{}}
    for layer,clips in LAYER_CLIPS.items():
        set_hidden(lower,layer!="lower")
        set_hidden(upper,layer!="upper")
        for clip in clips:
            count=manifest["operator"]["clips"][clip]
            entry[layer][clip]=[]
            if layer=="upper":
                entry["muzzle"][clip]=[]
            for frame in range(count):
                if smoke and frame not in smoke_frames(layer,clip,count):
                    continue
                phase=frame_phase(clip,frame,count)
                lower.rotation_euler.z=angle
                upper.rotation_euler.z=angle
                revised_pose("strafe" if clip.startswith("strafe") else clip,phase,-1 if clip=="strafe_left" else 1)
                if layer=="upper":
                    entry["muzzle"][clip].append(muzzle_offset())
                filename=f"military_v2_{layer}_{index}_{clip}_{frame}.png"
                if not (resume and index%12==0 and frame in smoke_frames(layer,clip,count) and (OUT/filename).is_file()):
                    render(scene,filename)
                entry[layer][clip].append("res://art/operator_v2_generated/"+filename)
    manifest["operator"]["directions"].append(entry)
if smoke:
    print("PASS Ranger expanded animation smoke")
else:
    (OUT/"operator.json").write_text(json.dumps(manifest["operator"],indent=2))
    print("PASS military V2 production render, 48 directions and independent combat layers")
