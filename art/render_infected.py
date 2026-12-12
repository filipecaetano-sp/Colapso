"""Original infected actor with the laboratory projection."""
import bpy
import math
import random
import json
import sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view
sys.path.insert(0,str(Path(__file__).resolve().parent))
from enemy_gait import GAITS, ANKLE_GROUND, foot_target, leg_angles, hand_target
from actor_mesh import shell, limb, TORSO, HEAD, LIMB

OUT = Path.cwd() / "art" / "infected_generated"
OUT.mkdir(parents=True, exist_ok=True)
random.seed(703)
W, H = 1600, 1040
ROOM_SCALE = 15.8
SPRITE_SIZE = 320
SPRITE_SCALE = 3.45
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
scene.render.film_transparent=True
# Six original mesh sets, all rigged to the existing tested joint hierarchy.
def pivot(name,xyz,parent=None):
    node=bpy.data.objects.new(name,None)
    scene.collection.objects.link(node)
    if parent: node.parent=parent
    node.location=xyz
    return node
yaw=pivot("Ground direction",(0,0,0))
root=pivot("Articulated body",(0,0,0),yaw)
pelvis=pivot("Pelvis",(0,0,.78),root)
torso=pivot("Hunched torso",(0,.012,.08),pelvis)
neck=pivot("Forward neck",(0,-.035,.55),torso)
legs=[];arms=[]
for side in (-1,1):
    hip=pivot("Hip "+str(side),(side*.115,0,0),pelvis)
    knee=pivot("Knee",(0,0,-.345),hip)
    ankle=pivot("Ankle",(0,0,-.335),knee)
    legs.append((hip,knee,ankle))
    shoulder=pivot("Shoulder "+str(side),(side*.258,-.003,.43),torso)
    elbow=pivot("Elbow",(0,0,-.30),shoulder)
    arms.append((shoulder,elbow,side))
families={
 "common":(1.0,1.0,(.20,.14,.09),(.11,.14,.16),(.44,.39,.30),"civilian"),
 "runner":(.76,.78,(.24,.27,.25),(.10,.11,.12),(.52,.45,.36),"sleeveless"),
 "brute":(1.23,1.12,(.16,.17,.12),(.18,.15,.10),(.39,.35,.27),"hazmat"),
 "limper":(.95,1.0,(.12,.22,.31),(.17,.18,.20),(.45,.41,.34),"orderly"),
 "dragger":(1.08,1.05,(.24,.18,.10),(.11,.12,.10),(.40,.36,.27),"worker"),
 "crawler":(.87,.88,(.20,.22,.17),(.14,.14,.12),(.50,.44,.35),"patient")
}
family_meshes={}; family_legs={}
for family,(width,depth,shirt_c,pants_c,skin_c,kind) in families.items():
    before=set(scene.objects)
    skin=material(family+" mottled skin",skin_c,.87,detail=.27)
    dark=material(family+" deep features",tuple(c*.45 for c in skin_c),.92,detail=.22)
    cloth=material(family+" worn garment",shirt_c,.93,detail=.32)
    pants=material(family+" trousers",pants_c,.92,detail=.26)
    trim=material(family+" seams",tuple(c*.64 for c in shirt_c),.88,detail=.21)
    shoe=material(family+" footwear",(.048,.042,.038),.93,detail=.18)
    eye=material(family+" clouded eye",(.61,.58,.43),.64)
    hair=material(family+" hair",(.055,.041,.03),.96,detail=.22)
    highlight=material(family+" identifying fabric",(.54,.34,.11) if family in ("brute","dragger") else (.37,.42,.42),.87,detail=.16)
    shell("Contoured pelvis",(0,0,0),(.206*width,.146*depth,.145),TORSO,pants,pelvis,32)
    shell("Individual garment torso",(0,0,.28),(.278*width,.161*depth,.32),TORSO,cloth,torso,40)
    shell("Shoulder and back silhouette",(0,.061,.39),(.26*width,.15*depth,.20),TORSO,cloth,torso,32)
    shell("Neck",(0,0,.055),(.075,.081,.12),LIMB,skin,neck,32)
    shell("Bony skull",(0,-.028,.17),(.123*min(width,1.08),.132,.165),HEAD,skin,neck,40)
    shell("Jaw",(0,-.070,.105),(.099,.106,.08),HEAD,skin,neck,28)
    for side in (-1,1):
        shell("Ear",(side*.118,-.027,.17),(.027,.036,.049),HEAD,skin,neck,20)
        shell("Sunken eye",(side*.053,-.148,.194),(.033,.022,.023),HEAD,dark,neck,20)
        shell("Clouded iris",(side*.053,-.167,.194),(.014,.010,.011),HEAD,eye,neck,16)
    shell("Nose bridge",(0,-.159,.159),(.033,.036,.047),HEAD,skin,neck,20)
    shell("Mouth",(0,-.151,.098),(.05,.018,.017),HEAD,dark,neck,20)
    if family in ("common","limper","dragger"):
        shell("Uneven hair cap",(0,.005,.258),(.122,.123,.074),HEAD,hair,neck,32)
    if kind=="hazmat":
        shell("Heavy hood",(0,.029,.18),(.174,.164,.191),HEAD,cloth,neck,36)
        box("Torn hood rim",(0,-.126,.177),(.22,.04,.19),trim,.021,neck)
        for side in (-1,1):
            box("Protective shoulder pad",(side*.27,.013,.42),(.16,.23,.16),highlight,.025,torso)
        box("Respirator pack",(0,.19,.29),(.29,.15,.32),trim,.03,torso)
    elif kind=="civilian":
        for side in (-1,1): box("Open jacket lapel",(side*.09,-.146,.34),(.061,.039,.27),trim,.008,torso)
        box("Jacket back panel",(0,.143,.29),(.32,.05,.31),trim,.018,torso)
    elif kind=="sleeveless":
        for side in (-1,1): box("Tank top shoulder strap",(side*.13,-.025,.53),(.068,.19,.045),trim,.008,torso)
    elif kind=="orderly":
        box("Orderly badge",(-.12,-.155,.40),(.068,.018,.085),highlight,.007,torso)
    elif kind=="worker":
        for side in (-1,1): box("Utility suspender",(side*.12,-.15,.31),(.07,.02,.29),highlight,.006,torso)
        box("Heavy utility pouch",(.17,.12,.19),(.16,.12,.18),trim,.025,torso)
    else:
        for j in range(3): box("Hospital gown tie",(0,.139,.22+j*.09),(.20,.022,.025),highlight,.005,torso)
    leg_before=set(scene.objects)
    for hip,knee,ankle in legs:
        limb("Shaped thigh",(0,0,-.015),(0,0,-.32),.104*width,pants,hip,1.03,32)
        limb("Shaped shin",(0,0,-.023),(0,0,-.28),.083*width,pants,knee,segments=32)
        box("Footwear",(0,-.052,-.047),(.166*width,.28,.132),shoe,.028,ankle)
        if kind in ("hazmat","worker"):
            box("Protective knee panel",(0,-.087,0),(.15*width,.065,.14),trim,.018,knee)
    family_legs[family]=[o for o in scene.objects if o.type=="MESH" and o not in leg_before]
    for shoulder,elbow,side in arms:
        limb("Anatomical upper arm",(0,0,-.02),(0,0,-.29),.083*width,skin if kind=="sleeveless" else cloth,shoulder,segments=36)
        if kind=="civilian" or kind=="worker":
            limb("Ragged sleeve",(0,0,-.02),(0,0,-.19 if side<0 else -.12),.105*width,cloth,shoulder,segments=32)
        if kind=="orderly" and side<0:
            box("Asymmetric sleeve wrap",(0,0,-.15),(.17,.17,.14),trim,.015,shoulder)
        limb("Tapered forearm",(0,0,-.01),(0,0,-.235),.068*width,skin,elbow,segments=32)
        shell("Bony hand",(0,-.016,-.265),(.064*width,.048,.081),HEAD,skin,elbow,24)
        for finger in range(4):
            limb("Finger",((finger-1.5)*.025,-.025,-.29),((finger-1.5)*.025,-.05,-.345),.012,skin,elbow,segments=16)
    family_meshes[family]=[o for o in scene.objects if o.type=="MESH" and o not in before]
def family_for(clip):
    for prefix,family in (("brute","brute"),("crawl","crawler"),("runner_","runner"),("limper_","limper"),("dragger_","dragger")):
        if clip.startswith(prefix): return family
    return {"run":"runner","limp":"limper","drag":"dragger"}.get(clip,"common")
def select_model(clip):
    family=family_for(clip)
    for key,meshes in family_meshes.items():
        for mesh in meshes: mesh.hide_render=key!=family
    if family=="crawler":
        for mesh in family_legs[family]: mesh.hide_render=True

area("Actor key",(-4,-3,8),(0,0,1),1450,7,(.82,.90,1))
area("Actor fill",(3,3,5),(0,0,1),580,4,(1,.83,.64))
cam=camera(scene,(0,0,.73),SPRITE_SCALE,SPRITE_SIZE,SPRITE_SIZE)
origin=screen(scene,cam,(0,0,0),SPRITE_SIZE,SPRITE_SIZE)
clips={"idle":4,"walk":10,"run":10,"limp":10,"drag":10,"crawl":10,
       "attack":6,"hit":3,"death":6,"crawl_idle":4,"crawl_attack":6,"crawl_hit":3,"crawl_death":6,
       "brute_idle":4,"brute_walk":10,"brute_attack":6,"brute_hit":3,"brute_death":6}
for family in ("runner","limper","dragger"):
    for action in ("idle","attack","hit","death"):
        clips[family+"_"+action]=clips[action]
DIRECTIONS=48
LOOPS={"idle","walk","run","limp","drag","crawl","crawl_idle","brute_idle","brute_walk","runner_idle","limper_idle","dragger_idle"}
manifest={"schema":2,"actor":"quarantine_infected_v4","families":list(families),"size":SPRITE_SIZE,"anchor":origin,
          "scale":round((W/ROOM_SCALE)/(SPRITE_SIZE/SPRITE_SCALE),6),
          "clips":clips,"directions":[]}

def ease(t):
    t=max(0.0,min(1.0,t))
    return t*t*(3-2*t)

def leg_pose(phase,clip):
    for i,(hip,knee,ankle) in enumerate(legs):
        if clip in GAITS:
            y,z,_=foot_target(clip,phase,i)
        else:
            y,z=(-.038 if i==0 else .038),ANKLE_GROUND
        h,k,a=leg_angles(y,z-pelvis.location.z)
        hip.rotation_euler=(h,0,0)
        knee.rotation_euler=(k,0,0)
        ankle.rotation_euler=(a,0,0)

def planted_arm(shoulder,elbow,side,phase,walking):
    # Solve the two-link arm in world space, then convert back to joint local axes.
    # Use a fixed root-relative floor plane, not arbitrary Euler oscillation.
    bpy.context.view_layer.update()
    base=shoulder.matrix_world.translation
    local=yaw.matrix_world.inverted() @ base
    y,z=hand_target(phase,side,walking)
    target=yaw.matrix_world @ Vector((local.x+side*.12,local.y+y,z))
    reach=target-base
    distance=reach.length
    a,b=.30,.27
    if distance<.001:
        return
    direction=reach.normalized()
    distance=min(a+b-.002,max(abs(a-b)+.002,distance))
    target=base+direction*distance
    pole=yaw.matrix_world.to_quaternion() @ Vector((side,0,.45))
    pole=(pole-direction*pole.dot(direction)).normalized()
    along=(a*a-b*b+distance*distance)/(2*distance)
    height=math.sqrt(max(0,a*a-along*along))
    joint=base+direction*along+pole*height
    upper=(joint-base).to_track_quat("-Z","Y")
    lower=(target-joint).to_track_quat("-Z","Y")
    shoulder.rotation_mode="QUATERNION"
    shoulder.rotation_quaternion=shoulder.parent.matrix_world.to_quaternion().inverted() @ upper
    elbow.rotation_mode="QUATERNION"
    elbow.rotation_quaternion=upper.inverted() @ lower

def pose(clip,phase):
    root.rotation_euler=(0,0,0)
    root.location=(0,0,0)
    pelvis.location.z=GAITS[clip][3] if clip in GAITS else .75
    brute=clip.startswith("brute_")
    root.scale=(1.15,1.0,1.0) if brute else (1.0,1.0,1.0)
    torso.scale=(1.13,1.08,1.04) if brute else (1.0,1.0,1.0)
    torso.rotation_euler=(-.16,0,0)
    neck.rotation_euler=(.10,0,0)
    crawling=clip.startswith("crawl")
    for hip,knee,ankle in legs:
        for obj in hip.children_recursive:
            obj.hide_render=crawling
    if not crawling:
        leg_pose(phase,clip)
    base_clip=clip.removeprefix("crawl_").removeprefix("brute_").removeprefix("runner_").removeprefix("limper_").removeprefix("dragger_") if clip!="crawl" else "walk"
    if crawling:
        pelvis.location.z=.14
        torso.rotation_euler.x=1.15
        neck.rotation_euler.x=-.55
    swing=math.sin(phase*math.tau)
    if crawling:
        torso.rotation_euler.y=.055*swing if clip=="crawl" else 0
        pelvis.location.y=.025*swing if clip=="crawl" else 0
        if clip=="crawl_idle":
            torso.rotation_euler.x=1.15+.035*swing
            neck.rotation_euler.x=-.55+.025*swing
    else:
        pelvis.location.y=0
        if clip in GAITS:
            torso.rotation_euler.y={"walk":.06,"run":.09,"limp":.15,"drag":.20,"brute_walk":.12}[clip]*swing
            neck.rotation_euler.y=-.06*swing
            if clip=="run": torso.rotation_euler.x=.30
            if clip=="drag": torso.rotation_euler.x=.38
            if brute: torso.rotation_euler.x=.22+.07*abs(swing)
        elif base_clip=="idle":
            torso.rotation_euler.x=(-.06 if brute else -.16)+.025*swing
    attack=0.0
    recoil=0.0
    if base_clip=="attack":
        attack=ease(phase/.80)
        torso.rotation_euler.x=(1.15-.17*attack) if crawling else (-.16-.20*attack)
    elif base_clip=="hit":
        recoil=1-ease(phase)
        torso.rotation_euler.x=(1.15-.20*recoil) if crawling else (.35*recoil-.16)
        neck.rotation_euler.x=(-.55+.20*recoil) if crawling else .30*recoil
    elif base_clip=="death":
        fall=ease(phase)
        if crawling:
            torso.rotation_euler.x=1.15+.30*fall
            torso.rotation_euler.y=.20*fall
            pelvis.location.z=.14-.045*fall
        else:
            root.rotation_euler.x=-math.pi*.49*fall
            root.location=(0,-.55*fall,.14*fall)
    for shoulder,elbow,side in arms:
        shoulder.rotation_mode="XYZ"
        elbow.rotation_mode="XYZ"
        if clip in {"crawl","crawl_idle"}:
            planted_arm(shoulder,elbow,side,phase,clip=="crawl")
        elif crawling:
            pull=math.sin(phase*math.tau+(math.pi if side>0 else 0)) if clip=="crawl" else 0
            shoulder.rotation_euler=(.78+.48*pull-.42*attack,side*.42,side*.12)
            elbow.rotation_euler=(-.82-.35*pull-.22*attack,0,0)
            if base_clip=="death": shoulder.rotation_euler.y=side*(.42+.24*ease(phase))
        else:
            walk={"walk":.34,"run":.65,"limp":.26,"drag":.15,"brute_walk":.21}.get(clip,.025)*swing*side
            shoulder.rotation_euler=(-.28+walk-1.05*attack+.25*recoil,side*(.24 if brute else .14),side*.07)
            elbow.rotation_euler=(-.28-.32*attack,0,0)
            if base_clip=="death":
                shoulder.rotation_euler.y=side*.46*ease(phase)

# Smoke frames cover the four cardinal orientations, neutral stance and the
# extreme attack/fall silhouettes. They are reused after independent PNG checks.
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
smoke="--smoke" in args
resume="--resume-smoke" in args
def smoke_frame(index,clip,frame):
    return index%12==0 and frame in (0, (clips[clip]//2 if clip not in LOOPS else max(1,clips[clip]//4)))

for index in range(DIRECTIONS):
    if smoke and index%12!=0:
        continue
    screen_yaw=index*math.tau/DIRECTIONS
    angle=math.atan2(math.sin(screen_yaw),math.cos(screen_yaw)/ANGLE.z)
    yaw.rotation_euler.z=angle
    tip=screen(scene,cam,(math.sin(angle),-math.cos(angle),0),SPRITE_SIZE,SPRITE_SIZE)
    direction={"angle":round(math.atan2(tip[1]-origin[1],tip[0]-origin[0]),7),"clips":{}}
    for clip,count in clips.items():
        names=[]
        for frame in range(count):
            phase=frame/count if clip in LOOPS else frame/(count-1)
            name=f"infected_{index:02d}_{clip}_{frame:02d}.png"
            selected=smoke_frame(index,clip,frame)
            if smoke and not selected:
                continue
            if not (resume and selected and (OUT/name).is_file()):
                pose(clip,phase)
                select_model(clip)
                render(scene,name)
            names.append(name)
        direction["clips"][clip]=names
    manifest["directions"].append(direction)
if smoke:
    print("PASS isolated infected smoke render: 240 representative frames")
else:
    (OUT/"raw.json").write_text(json.dumps(manifest,indent=2))
    print("PASS original infected locomotion library: 48 directions, 8352 rendered frames")
