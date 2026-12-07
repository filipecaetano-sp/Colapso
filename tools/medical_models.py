"""Original dimensional medical/lab props for the offline Blender renderer."""
import bpy
import math

def material(name,color,metal=0.0,rough=0.5,wear=0.12):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    n=m.node_tree.nodes
    l=m.node_tree.links
    p=n.get("Principled BSDF")
    p.inputs["Metallic"].default_value=metal
    p.inputs["Roughness"].default_value=rough
    p.inputs["Base Color"].default_value=(*color,1)
    noise=n.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value=38
    noise.inputs["Detail"].default_value=3
    ramp=n.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position=.18
    ramp.color_ramp.elements[0].color=(*(max(0,c*(1-wear)) for c in color),1)
    ramp.color_ramp.elements[1].position=.84
    ramp.color_ramp.elements[1].color=(*(min(1,c*(1+wear)) for c in color),1)
    l.new(noise.outputs["Fac"],ramp.inputs[0])
    l.new(ramp.outputs[0],p.inputs["Base Color"])
    bump=n.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value=.16
    bump.inputs["Distance"].default_value=.015
    l.new(noise.outputs["Fac"],bump.inputs["Height"])
    l.new(bump.outputs["Normal"],p.inputs["Normal"])
    return m

def box(name,pos,size,mat,bevel=.025):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=bpy.context.object
    o.name=name
    o.dimensions=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(mat)
    if bevel:
        mod=o.modifiers.new("rounded manufactured edges","BEVEL")
        mod.width=bevel
        mod.segments=3
        mod=o.modifiers.new("weighted normals","WEIGHTED_NORMAL")
    return o

def cyl(name,pos,radius,depth,mat,axis="z"):
    bpy.ops.mesh.primitive_cylinder_add(vertices=32,radius=radius,depth=depth,location=pos)
    o=bpy.context.object
    o.name=name
    if axis=="x": o.rotation_euler.y=math.pi/2
    if axis=="y": o.rotation_euler.x=math.pi/2
    o.data.materials.append(mat)
    for p in o.data.polygons: p.use_smooth=True
    mod=o.modifiers.new("rim bevel","BEVEL")
    mod.width=min(.012,radius*.18)
    mod.segments=2
    o.modifiers.new("weighted normals","WEIGHTED_NORMAL")
    return o

def make(kind):
    steel=material("brushed stainless steel",(.32,.38,.39),.78,.31)
    enamel=material("aged medical enamel",(.61,.68,.65),.15,.43)
    rubber=material("dark rubber",(.035,.047,.045),0,.8)
    vinyl=material("worn teal vinyl",(.075,.22,.22),0,.57,.23)
    dark=material("powder coated frame",(.075,.09,.10),.32,.45)
    amber=material("warning amber",(.68,.32,.07),.12,.38)
    screen=material("green grey display",(.045,.21,.17),.2,.28)
    glass=material("opaque observation window",(.16,.32,.35),.3,.19)
    white=material("off-white instruments",(.72,.72,.65),.12,.4)
    red=material("emergency control",(.43,.055,.037),.1,.45)
    def B(name,p,s,m,b=.025): return box(name,p,s,m,b)
    def C(name,p,r,d,m,a="z"): return cyl(name,p,r,d,m,a)
    def wheels(xs,ys):
        for x in xs:
            for y in ys:
                C("caster tire",(x,y,.09),.09,.055,rubber,"y")
                C("caster hub",(x,y,.09),.041,.065,steel,"y")
                B("caster fork",(x,y,.19),(.08,.08,.12),steel,.012)
    if kind=="surgical_table":
        wheels((-.71,.71),(-.24,.24))
        B("base",(0,0,.23),(1.65,.55,.13),dark)
        B("lift pedestal",(0,0,.49),(.48,.43,.52),steel)
        B("table frame",(0,0,.79),(2.03,.70,.12),steel)
        for x,w in [(-.67,.62),(.02,.70),(.69,.61)]:
            B("segmented mattress",(x,0,.89),(w,.63,.17),vinyl,.055)
        for side in (-1,1):
            B("accessory rail",(0,side*.36,.78),(1.82,.045,.055),steel,.012)
            for x in (-.7,.5):
                B("rail mount",(x,side*.32,.76),(.07,.11,.09),dark,.012)
        B("control housing",(.79,-.4,.69),(.27,.10,.17),enamel)
        for x in (.72,.79,.86): C("control key",(x,-.46,.72),.025,.018,amber,"y")
    elif kind=="med_cart":
        wheels((-.39,.39),(-.24,.24))
        B("cabinet",(0,0,.52),(.94,.59,.64),enamel)
        for i in range(4):
            z=.30+i*.15
            B("drawer front",(0,-.309,z),(.85,.045,.133),white,.012)
            B("drawer handle",(0,-.35,z+.01),(.32,.045,.034),steel,.010)
        B("worktop",(0,0,.86),(1.02,.69,.075),steel)
        for y in (-.31,.31): B("tray lip",(0,y,.91),(1,.035,.06),steel,.008)
        B("instrument tray",(-.24,.06,.923),(.40,.32,.035),steel)
        for i in range(3): B("sealed dressing",(-.34+i*.11,.07,.958),(.075,.20,.036),white,.01)
        for x in (.18,.32): C("medicine bottle",(x,.05,.96),.055,.15,white)
        C("cap",(.18,.05,1.045),.054,.025,amber)
        C("cap",(.32,.05,1.045),.054,.025,red)
        for y in (-.20,.20): B("handle support",(.57,y,.81),(.15,.04,.04),steel)
        B("push handle",(.65,0,.81),(.05,.43,.045),steel)
    elif kind=="lab_station":
        for x in (-.82,.82):
            for y in (-.30,.30): B("leg",(x,y,.42),(.10,.10,.84),steel)
        B("bench top",(0,0,.86),(1.90,.80,.10),dark)
        B("instrument housing",(-.55,.02,1.08),(.65,.59,.38),enamel)
        B("display",(-.55,-.29,1.13),(.44,.035,.20),screen,.012)
        for i in range(4): C("status indicator",(-.70+i*.10,-.316,1.00),.019,.018,amber,"y")
        B("sample rack",(.25,.12,.96),(.48,.30,.10),steel)
        for x in (.10,.25,.40):
            for y in (.05,.19):
                C("sample vial",(x,y,1.08),.035,.18,glass)
                C("vial cap",(x,y,1.18),.04,.025,white)
        B("terminal keyboard",(.65,-.19,.94),(.42,.25,.05),dark)
        for x in range(5):
            for y in range(3): B("keyboard key",(.50+x*.067,-.27+y*.067,.974),(.045,.045,.015),white,.003)
        B("lower cabinet",(-.55,0,.48),(.60,.63,.58),enamel)
        B("cabinet handle",(-.55,-.34,.56),(.30,.045,.045),steel)
    elif kind=="containment_pod":
        B("reinforced base",(0,0,.16),(1.87,.79,.26),dark,.07)
        B("housing",(0,0,.53),(1.77,.74,.68),steel,.10)
        B("upper inspection lid",(0,0,.90),(1.61,.64,.17),glass,.08)
        for x in (-.68,.68):
            B("end reinforcement",(x,0,.95),(.16,.71,.14),enamel,.035)
        for y in (-.32,.32):
            B("side reinforcement",(0,y,.84),(1.45,.075,.10),steel)
            for x in (-.6,-.2,.2,.6): C("locking bolt",(x,y,.905),.032,.045,dark)
        B("diagnostic panel",(.87,0,.70),(.22,.54,.24),dark)
        B("display",(.87,0,.835),(.15,.25,.03),screen,.01)
        for y in (-.17,.17): C("status lamp",(.87,y,.85),.029,.028,amber)
        for x in (-.69,.69):
            B("hazard stripe",(x,0,.997),(.055,.47,.012),amber,.004)
    else:
        raise ValueError("Unknown original medical model "+kind)
