"""Render original detailed mesh families independently of all map/actor caches."""
import bpy, json, math, sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

sys.path.insert(0,str(Path.cwd()/"art"))
from environment_model_catalog import FAMILIES, PIXELS_PER_METRE, SIZE, VARIANTS, REVISION

OUT=Path("build/prop-model-library")
OUT.mkdir(parents=True,exist_ok=True)
ANGLE=Vector((0,-8,22)).normalized()
records=[]

def material(name,color,rough=.65,metal=0,wear=.12):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    nodes=m.node_tree.nodes;links=m.node_tree.links
    bs=nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value=(*color,1)
    bs.inputs["Roughness"].default_value=rough
    bs.inputs["Metallic"].default_value=metal
    if wear:
        noise=nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value=34
        noise.inputs["Detail"].default_value=3
        ramp=nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color=tuple(v*(1-wear) for v in color)+(1,)
        ramp.color_ramp.elements[1].color=tuple(min(1,v*(1+wear)) for v in color)+(1,)
        links.new(noise.outputs["Fac"],ramp.inputs[0])
        links.new(ramp.outputs["Color"],bs.inputs["Base Color"])
        bump=nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value=.16
        bump.inputs["Distance"].default_value=.012
        links.new(noise.outputs["Fac"],bump.inputs["Height"])
        links.new(bump.outputs["Normal"],bs.inputs["Normal"])
    return m

def box(name,pos,dim,mat,bevel=.018):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=bpy.context.object;o.name=name;o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(mat)
    if bevel:
        mod=o.modifiers.new("Rounded manufactured edges","BEVEL")
        mod.width=min(bevel,min(dim)*.23);mod.segments=3
    return o

def cylinder(name,a,b,r,mat,vertices=24):
    a,b=Vector(a),Vector(b)
    delta=b-a
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=r,depth=delta.length,location=(a+b)/2)
    o=bpy.context.object;o.name=name
    o.rotation_euler=delta.to_track_quat("Z","Y").to_euler()
    o.data.materials.append(mat)
    for poly in o.data.polygons:
        if len(poly.vertices)==4:poly.use_smooth=True
    return o

def beam(name,a,b,r,mat):
    return cylinder(name,a,b,r,mat,12)

def wheel(x,y,z,r,metal,rubber):
    cylinder("Rubber tire",(x-.045,y,z),(x+.045,y,z),r,rubber)
    cylinder("Metal wheel hub",(x-.052,y,z),(x+.052,y,z),r*.63,metal)
    cylinder("Axle cap",(x-.06,y,z),(x+.06,y,z),r*.22,rubber)

def area(scene,pos,power,color,size):
    bpy.ops.object.light_add(type="AREA",location=pos)
    o=bpy.context.object;o.rotation_euler=(-o.location).to_track_quat("-Z","Y").to_euler()
    o.data.energy=power;o.data.color=color;o.data.size=size

def setup():
    bpy.ops.object.select_all(action="SELECT");bpy.ops.object.delete(use_global=False)
    # Discard unreferenced data between renders; no accumulation of old meshes.
    for collection in (bpy.data.meshes,bpy.data.materials,bpy.data.cameras,bpy.data.lights):
        for item in list(collection):
            if item.users==0:collection.remove(item)
    scene=bpy.context.scene
    scene.render.engine="CYCLES";scene.cycles.device="CPU"
    scene.cycles.samples=20;scene.cycles.use_denoising=True
    scene.render.film_transparent=True
    scene.render.resolution_x=SIZE;scene.render.resolution_y=SIZE
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format="PNG";scene.render.image_settings.color_mode="RGBA"
    scene.world.use_nodes=True
    bg=scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value=(.30,.36,.40,1);bg.inputs[1].default_value=.38
    bpy.ops.object.camera_add(location=ANGLE*20)
    cam=bpy.context.object;cam.rotation_euler=(-cam.location).to_track_quat("-Z","Y").to_euler()
    cam.data.type="ORTHO";cam.data.ortho_scale=SIZE/PIXELS_PER_METRE;scene.camera=cam
    area(scene,(-3,-4,7),1000,(.90,.96,1),4)
    area(scene,(4,2,6),650,(1,.83,.65),5)
    area(scene,(0,5,4),300,(.66,.83,1),4)
    return scene,cam

def construct(family,w,d,variant):
    palette=((.20,.29,.25),(.27,.30,.21),(.17,.25,.31))
    enamel=material("Scuffed enamel",palette[variant],.62,.14,.25)
    steel=material("Brushed steel",(.29,.34,.35),.42,.68)
    zinc=material("Warm aged zinc",(.43,.44,.39),.48,.55)
    black=material("Black rubber",(.035,.043,.046),.86)
    cream=material("Off-white medical enamel",(.55,.60,.55),.48,.12)
    cloth=material("Heavy vinyl and canvas",((.18,.32,.31),(.26,.34,.22),(.26,.32,.39))[variant],.89,0,.22)
    linen=material("Used linen",(.62,.64,.56),.93,0,.20)
    warning=material("Ochre warning",(.62,.39,.075),.65)
    red=material("Emergency red",(.48,.065,.04),.64)
    paper=material("Paper and labels",(.63,.60,.48),.91)
    glass=material("Display glass",(.035,.13,.15),.28,.15,.03)
    copper=material("Oxidized copper",(.40,.19,.075),.55,.64)
    def B(name,x,y,z,a,b,h,mat,bevel=.018):
        return box(name,(x*w,y*d,z+h/2),(a*w,b*d,h),mat,bevel)
    def bolt(x,y,z,r=.018):
        cylinder("Exposed fastener",(x*w,y*d,z),(x*w,y*d,z+.016),r,zinc,12)
    def posts(z,h,mat=steel):
        for x in (-.40,.40):
            for y in (-.36,.36):
                B("Support leg",x,y,z,.065,.09,h,mat)
    def label(x,y,z,a=.22,b=.16):
        B("Identification plate",x,y,z,a,b,.012,paper,.003)
        for i in range(3):
            B("Printed code",x,y+(i-1)*b*.20,z+.012,a*.66,b*.08,.004,black,.001)
    def monitor(x,y,z,wide=.24):
        B("Screen pedestal",x,y,z,wide*.62,.20,.045,black)
        B("Screen neck",x,y,z+.045,wide*.14,.075,.12,steel)
        B("Rugged display enclosure",x,y,z+.14,wide,.12,.29,black)
        B("Screen glass",x,y-.068,z+.17,wide*.84,.026,.22,glass,.008)
        for i in range(3):
            B("Monitor status key",x+(i-1)*wide*.18,y-.085,z+.15,wide*.08,.016,.018,warning if i==variant else zinc,.003)
        B("Keyboard",x,y-.22,z,wide*.89,.23,.028,black)
        for row in range(3):
            for col in range(7):
                B("Key",x+(col-3)*wide*.105,y-.28+row*.065,z+.028,wide*.075,.046,.009,zinc,.002)
    if family in ("reception_desk","triage_desk","dispensing_counter","security_desk","research_station","control_console","evidence_terminal"):
        industrial=family in ("security_desk","control_console","evidence_terminal")
        lab=family=="research_station"
        surface=.88 if family!="dispensing_counter" else 1.02
        posts(.03,surface-.05,steel)
        B("Cross brace",0,.30,.17,.91,.08,.07,steel)
        B("Work surface",0,0,surface,.98,.94,.075,steel if industrial or lab else cream,.032)
        for x in (-.37,.37):
            B("Drawer casing",x,.02,.13,.21,.68,surface-.20,enamel)
            for i in range(3):
                z=.19+i*(surface-.25)/3
                B("Individual drawer front",x,-.34,z,.19,.045,(surface-.30)/3,steel if i==variant else enamel)
                B("Drawer handle",x,-.38,z+.08,.085,.035,.024,black)
        if family=="reception_desk":
            B("Raised reception privacy panel",0,.37,surface+.07,.96,.15,.30,enamel,.025)
            monitor(-.25,.12,surface+.075,.20)
            monitor(.25,.12,surface+.075,.20)
            label(0,-.18,surface+.075,.13,.19)
        elif family=="dispensing_counter":
            B("Dispensing partition",0,.35,surface+.07,.96,.12,.23,cream)
            for i in range(5):
                B("Medicine carton",-.29+i*.13,.14,surface+.075,.085,.18,.10+(i%2)*.06,paper if i%2 else cream)
                B("Carton label",-.29+i*.13,.14,surface+.18+(i%2)*.06,.07,.10,.006,red if i%2 else warning,.002)
        elif industrial:
            monitor(-.21,.12,surface+.075,.32)
            B("Control enclosure",.22,.12,surface+.075,.39,.38,.16,enamel)
            for x in (.10,.22,.34):
                for y in (-.015,.13,.25):
                    cylinder("Indicator lamp",(x*w,y*d,surface+.235),(x*w,y*d,surface+.255),.023,red if (x+y)>.4 else warning)
            B("Emergency switch",.34,-.23,surface+.075,.10,.15,.08,red)
            label(.12,-.24,surface+.075,.15,.18)
            if family=="evidence_terminal":
                B("Evidence drive",.37,.31,surface+.075,.15,.17,.12,red)
        elif lab:
            monitor(-.23,.12,surface+.075,.27)
            B("Sample rack",.22,.12,surface+.075,.34,.25,.05,steel)
            for i in range(4):
                x=(.10+i*.08)*w;y=.12*d;z=surface+.125
                cylinder("Specimen vial",(x,y,z),(x,y,z+.15),.032,glass)
                cylinder("Sealed vial cap",(x,y,z+.15),(x,y,z+.18),.035,cream)
            B("Instrument body",.33,-.20,surface+.075,.20,.25,.13,enamel)
        else:
            monitor(-.22,.12,surface+.075,.26)
            B("Medical equipment case",.24,.09,surface+.075,.30,.30,.12,red)
            label(.24,.09,surface+.20,.16,.16)
            B("Folded document",.22,-.23,surface+.075,.24,.20,.012,paper)
    elif family=="waiting_bench":
        for x in (-.37,.37):
            B("Footed support",x,0,.02,.09,.78,.39,steel)
        B("Cross member",0,0,.25,.92,.12,.10,steel)
        for i in range(3):
            x=(i-1)*.32
            B("Seat shell",x,-.05,.41,.30,.76,.10,steel,.04)
            B("Padded seat",x,-.07,.51,.27,.66,.065,cloth,.04)
            B("Back rest frame",x,.31,.52,.29,.09,.49,steel,.035)
            B("Padded back",x,.27,.57,.26,.10,.38,cloth,.035)
        for x in (-.46,-.16,.16,.46):
            B("Armrest support",x,.0,.53,.025,.10,.21,steel)
            B("Armrest",x,.0,.73,.04,.60,.04,black)
    elif family=="wheelchair":
        for x in (-.37,.37):
            wheel(x*w,.08*d,.30,.28,steel,black)
            wheel(x*w,-.35*d,.085,.075,steel,black)
            beam("Tubular frame",(x*w,-.37*d,.14),(x*w,.28*d,.57),.028,steel)
            B("Arm support",x,.02,.48,.055,.52,.18,steel)
            B("Armrest padding",x,.02,.67,.09,.51,.055,black)
            beam("Push handle",(x*w,.34*d,.51),(x*w,.34*d,.98),.027,steel)
            B("Hand grip",x,.40,.94,.09,.18,.06,black)
        B("Seat cushion",0,.02,.46,.62,.62,.08,cloth,.035)
        B("Back sling",0,.30,.50,.62,.065,.42,cloth,.02)
        for x in (-.20,.20):
            B("Footrest",x,-.40,.14,.27,.15,.045,black)
    elif family=="bed":
        for x in (-.39,.39):
            for y in (-.37,.37):
                wheel(x*w,y*d,.065,.06,steel,black)
                B("Adjustable leg",x,y,.10,.075,.045,.46,steel)
        B("Lower stretcher frame",0,0,.23,.83,.80,.08,steel)
        B("Enamel bed frame",0,0,.54,.94,.96,.075,cream,.03)
        B("Mattress",0,0,.615,.87,.89,.16,linen,.065)
        B("Blanket",0,-.17,.78,.86,.54,.045,cloth,.025)
        for i in range(5):
            B("Blanket fold",0,-.38+i*.095,.82,.81,.018,.012,cloth,.004)
        B("Pillow",0,.31,.78,.59,.19,.10,linen,.045)
        for y in (-.45,.45):
            B("Head or foot rail",0,y,.57,.90,.05,.35,cream)
        for x in (-.45,.45):
            for y in (-.20,.14):
                B("Safety rail post",x,y,.66,.025,.025,.28,steel)
            B("Raised safety rail",x,-.03,.93,.035,.40,.045,steel)
    elif family=="cabinet":
        B("Recessed plinth",0,0,.02,.91,.86,.12,black)
        B("Cabinet shell",0,0,.14,.97,.94,1.62,enamel,.035)
        for x in (-.24,.24):
            B("Door panel",x,-.48,.19,.44,.035,1.51,steel if variant==1 else enamel,.014)
            for z in (.36,1.40):
                for i in range(4):
                    B("Vent slot",x,-.503,z+i*.048,.25,.018,.022,black,.003)
            B("Vertical latch",x+(.11 if x<0 else -.11),-.51,.78,.043,.05,.24,black)
            B("Hinge plate",x+(-.17 if x<0 else .17),-.51,.34,.045,.035,.09,zinc)
        label(0,0,1.765,.30,.24)
        for x in (-.41,.41):
            for y in (-.36,.36):bolt(x,y,1.765)
    elif family=="shelves":
        for x in (-.46,.46):
            for y in (-.43,.43):B("Upright steel frame",x,y,.04,.05,.06,1.69,steel)
        for z in (.15,.52,.91,1.30,1.70):
            B("Reinforced shelf",0,0,z,.94,.92,.045,steel)
            B("Front shelf lip",0,-.46,z,.96,.035,.075,enamel)
            if z<1.70:
                for i in range(4):
                    if (i+round(z*10)+variant)%5==0:continue
                    x=-.34+i*.225
                    h=.14+.045*((i+variant)%3)
                    B("Supply carton",x,.03,z+.05,.18,.59,h,paper if i%2 else cream)
                    B("Supply label",x,-.27,z+.06,.12,.022,.07,warning if i%2 else red)
        B("Rear diagonal brace",0,.43,.37,.06,.035,1.0,steel)
    elif family=="crate":
        B("Heavy transport case",0,0,.02,.91,.89,.43,enamel,.05)
        B("Sealed lid",0,0,.45,.96,.94,.065,enamel,.035)
        for x in (-.38,.38):
            B("Reinforcement rail",x,0,.52,.08,.92,.025,steel)
            B("Locking clasp",x,-.47,.35,.095,.055,.14,zinc)
        for y in (-.40,.40):
            B("Base skid",0,y,.00,.93,.085,.07,black)
        B("Recessed handle",0,-.47,.20,.30,.04,.10,black)
        label(0,0,.52,.28,.32)
        for x in (-.43,.43):
            for y in (-.40,.40):bolt(x,y,.52)
    elif family=="cart":
        for x in (-.36,.36):
            for y in (-.34,.34):
                wheel(x*w,y*d,.065,.06,steel,black)
                B("Cart upright",x,y,.10,.07,.08,.80,steel)
        B("Lower equipment shelf",0,0,.19,.90,.87,.08,cream)
        B("Drawer case",0,0,.49,.88,.82,.38,enamel)
        for i in range(3):
            B("Drawer",0,-.44,.53+i*.108,.81,.045,.09,cream if variant==1 else enamel)
            B("Pull handle",0,-.48,.56+i*.108,.32,.035,.025,black)
        B("Raised cart tray",0,0,.89,.96,.90,.06,steel)
        B("Tray rail",0,.43,.95,.91,.035,.06,steel)
        B("First aid box",-.19,.05,.95,.34,.42,.11,red)
        B("Bandage package",.22,.05,.95,.25,.34,.08,linen)
    elif family=="generator":
        B("Heavy anti-vibration skid",0,0,.02,.98,.97,.15,black)
        B("Engine enclosure",-.07,0,.17,.78,.86,1.02,enamel,.045)
        B("Alternator housing",.36,0,.17,.25,.82,.79,steel,.04)
        B("Radiator panel",-.10,-.44,.33,.63,.055,.62,black)
        for i in range(10):
            B("Radiator cooling fin",-.10,-.48,.36+i*.053,.58,.028,.022,zinc,.002)
        B("Control gauge plate",.31,-.44,.65,.25,.05,.25,black)
        for x in (.24,.37):
            cylinder("Analog gauge",(x*w,-.47*d,.82),(x*w,-.51*d,.82),.058,cream)
        cylinder("Exhaust pipe",(-.36*w,.30*d,1.15),(-.36*w,.30*d,1.46),.055,copper)
        cylinder("Exhaust rain cap",(-.36*w,.30*d,1.46),(-.36*w,.30*d,1.49),.085,steel)
        B("Fuel hatch",.05,.0,1.19,.35,.35,.055,steel)
        cylinder("Fuel cap",(.05*w,0,1.245),(.05*w,0,1.30),.075,black)
        for x in (-.40,.30):
            B("Safety rail",x,.38,.19,.04,.055,.82,warning)
        label(-.12,0,1.19,.18,.22)
    else:
        raise ValueError(family)

for family,(w,d) in FAMILIES.items():
    for variant in range(VARIANTS):
        scene,cam=setup()
        construct(family,w,d,variant)
        bpy.context.view_layer.update()
        meshes=[o for o in scene.objects if o.type=="MESH"]
        assert len(meshes)>=8,(family,len(meshes))
        # Measure actual evaluated projection before rendering; no clipping.
        deps=bpy.context.evaluated_depsgraph_get()
        vertices=[]
        for obj in meshes:
            evaluated=obj.evaluated_get(deps)
            vertices.extend(evaluated.matrix_world@Vector(c) for c in evaluated.bound_box)
        projected=[world_to_camera_view(scene,cam,v) for v in vertices]
        assert all(.015<p.x<.985 and .015<p.y<.985 for p in projected),(family,"frame")
        origin=world_to_camera_view(scene,cam,Vector((0,0,0)))
        filename=f"{family}_{variant}.png"
        scene.render.filepath=str(OUT/filename)
        bpy.ops.render.render(write_still=True)
        records.append({"family":family,"variant":variant,"file":filename,"footprint":[w,d],
                        "origin":[round(origin.x*SIZE,4),round((1-origin.y)*SIZE,4)],
                        "parts":len(meshes)})
        print("PASS new 3D environment model",family,variant,len(meshes),"parts",flush=True)
(OUT/"models.json").write_text(json.dumps({"revision":REVISION,"models":records},indent=2))
print("PASS original environment mesh library",len(records),flush=True)
