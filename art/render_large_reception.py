"""Photographic PBR quarantine opening baked at native world scale."""
import bpy
import json, math, random, sys
from pathlib import Path
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

ROOT=Path.cwd()
sys.path.insert(0,str(ROOT/"art"))
from macro_pbr import apply, provenance
layout=json.loads((ROOT/"art/large_reception_layout.json").read_text())
W,H=layout["size"]
OUT=ROOT/"build/reception-large-floor.png"
OUT.parent.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.device="CPU"
scene.cycles.samples=32
scene.cycles.use_denoising=True
scene.cycles.denoiser="OPENIMAGEDENOISE"
scene.render.resolution_x=W
scene.render.resolution_y=H
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
scene.render.image_settings.color_mode="RGB"
scene.world.use_nodes=True
bg=scene.world.node_tree.nodes.get("Background")
bg.inputs[0].default_value=(.24,.31,.37,1)
bg.inputs[1].default_value=.32
ANGLE=Vector((0,-8,22)).normalized()
bpy.ops.object.camera_add(location=ANGLE*70)
cam=bpy.context.object
cam.rotation_euler=(-cam.location).to_track_quat("-Z","Y").to_euler()
cam.data.type="ORTHO"
cam.data.ortho_scale=47.4
cam.data.clip_end=200
scene.camera=cam
bpy.context.view_layer.update()
# Constant pixel/world scale inherited from the existing 1600px render.
px= W/47.4
py=px*ANGLE.z
def point(p,z=0):
    return ((p[0]-W/2)/px,(H/2-p[1])/py,z)
def material(name,c,rough=.85,metal=0,noise=False):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*c,1)
    shader.inputs["Roughness"].default_value=rough
    shader.inputs["Metallic"].default_value=metal
    if noise:
        n=m.node_tree.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value=90
        n.inputs["Detail"].default_value=4
        ramp=m.node_tree.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].color=tuple(v*.58 for v in c)+(1,)
        ramp.color_ramp.elements[1].color=tuple(min(1,v*1.24) for v in c)+(1,)
        m.node_tree.links.new(n.outputs["Fac"],ramp.inputs[0])
        m.node_tree.links.new(ramp.outputs[0],shader.inputs["Base Color"])
        bump=m.node_tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value=.22
        bump.inputs["Distance"].default_value=.035
        m.node_tree.links.new(n.outputs["Fac"],bump.inputs["Height"])
        m.node_tree.links.new(bump.outputs["Normal"],shader.inputs["Normal"])
    return m
def box(name,pos,dim,mat):
    bpy.ops.mesh.primitive_cube_add(size=1,location=pos)
    o=bpy.context.object
    o.name=name
    o.dimensions=dim
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    o.data.materials.append(mat)
    return o
def disc(name,pos,radius,depth,mat):
    bpy.ops.mesh.primitive_cylinder_add(vertices=48,radius=radius,depth=depth,location=pos)
    o=bpy.context.object
    o.name=name
    o.data.materials.append(mat)
    return o
def area(name,pos,power,color):
    bpy.ops.object.light_add(type="AREA",location=pos)
    light=bpy.context.object
    light.name=name
    light.rotation_euler=(Vector((pos[0],pos[1],0))-light.location).to_track_quat("-Z","Y").to_euler()
    light.data.energy=power
    light.data.size=7
    light.data.color=color
concrete=material("Weathered grey concrete",(.14,.17,.18),noise=True)
tiles=material("Hospital ceramic",(.30,.34,.33),noise=True)
utility=material("Maintenance concrete",(.16,.18,.15),noise=True)
seam=material("Dark joints",(.065,.075,.076))
dark=material("Deep shaft",(.009,.012,.013))
metal=material("Corroded steel",(.19,.21,.19),.55,.72,True)
paint=material("Worn ochre safety paint",(.39,.30,.12),noise=True)
apply(concrete,"macro_concrete",.86,.64,.48)
apply(utility,"macro_concrete",.78,.50,.52)
apply(tiles,"macro_tiles",.84,.68,.32)
apply(metal,"macro_metal",.85,.72,.44)
box("Continuous floor",(0,0,-.12),(50,38,.2),concrete)
# Distinct wings and continuous central corridor, no repeated arena texture.
for x,y,w,h,mat in [(1050,700,1700,1050,tiles),(3750,700,1700,1050,tiles),(1050,2400,1700,1050,tiles),(3750,2400,1700,1050,utility)]:
    box("Wing floor",point((x,y),-.009),(w/px,h/py,.016),mat)
    # Actual tile texture supplies its own grout; no overlapping artificial grid.
for x in (2170,2630):
    box("Corridor marking",point((x,1560),.006),(.045,29,.008),paint)
# Entrance screening lane, painted safety stencils and discarded paperwork.
white=material("Weathered safety stencils",(.65,.67,.58),noise=True)
red=material("Oxide emergency stripe",(.38,.085,.044),noise=True)
for y in (2375,2840):
    for x in range(1880,2920,95):
        o=box("Hazard chevron",point((x,y),.012),(.58,.10,.008),paint)
        o.rotation_euler.z=.46
for x in (1780,3020):
    box("Screening lane",point((x,2630),.011),(.06,4.1,.008),red)
def stencil(label,p,size):
    bpy.ops.object.text_add(location=point(p,.018))
    o=bpy.context.object
    o.data.body=label
    o.data.align_x="CENTER"
    o.data.align_y="CENTER"
    o.data.size=size
    o.data.materials.append(white)
stencil("QUARANTINE / OMEGA",(2400,2825),.44)
stencil("SCREENING 01",(2400,2340),.42)
stencil("SECTOR A",(1050,1050),.48)
stencil("SECTOR B",(3750,1050),.48)
stencil("SERVICE ACCESS",(2400,370),.44)
random.seed(1192)
paper=material("Discarded paperwork",(.46,.47,.41),noise=True)
grime=material("Oil and dirt",(.055,.060,.052),noise=True)
for i in range(160):
    x=random.uniform(220,4580); y=random.uniform(230,2900)
    o=box("Scuffed concrete",point((x,y),.020+i*.00001),(random.uniform(.06,.23),random.uniform(.025,.07),.003),grime)
    o.rotation_euler.z=random.uniform(0,math.tau)
for i in range(35):
    x=random.uniform(350,4450); y=random.uniform(450,2820)
    o=box("Abandoned paper",point((x,y),.025+i*.00002),(.15,.20,.005),paper)
    o.rotation_euler.z=random.uniform(0,math.tau)
for p in layout["portals"]:
    x,y=p["point"]
    loc=point((x,y),.025)
    if p["kind"]=="sewer":
        disc("Drain steel ring",loc,.51,.06,metal)
        disc("Open sewer",point((x,y),.065),.40,.035,dark)
        for angle in range(0,360,45):
            a=math.radians(angle)
            disc("Recessed bolt",(loc[0]+.455*math.cos(a),loc[1]+.455*math.sin(a),.091),.026,.034,metal)
        lid=disc("Displaced drain cover",point((x+95,y+28),.035),.49,.068,metal)
        for k in range(-3,4):
            box("Cover rib",(lid.location.x+k*.10,lid.location.y,.085),(.035,.60,.025),metal)
    else:
        box("Vent frame",loc,(1.05,.92,.08),metal)
        box("Open ventilation shaft",point((x,y),.075),(.81,.69,.035),dark)
        for dy in (-.39,.39):
            box("Vent lip",(loc[0],loc[1]+dy,.11),(.96,.08,.05),metal)
        for dx in (-.46,.46):
            for dy in (-.38,.38):
                disc("Vent fastener",(loc[0]+dx,loc[1]+dy,.13),.035,.025,metal)
        cover=box("Dislodged vent grille",point((x+100,y-18),.08),(.96,.8,.08),metal)
        for k in range(-3,4):
            box("Vent cover rib",(cover.location.x+k*.125,cover.location.y,.135),(.035,.72,.03),metal)
for i,x in enumerate((-18,-9,0,9,18)):
    for j,y in enumerate((-12,-4,4,12)):
        area("Fluorescent zone",(x,y,7),1400 if (i+j)%3 else 1050,(.80,.90,1.0) if (i+j)%3 else (1.0,.82,.58))
area("Emergency entrance flood",(0,-12,4),2100,(1.0,.72,.42))
area("Cold screening light",(-3,-9,5),1100,(.60,.83,1.0))
area("Sector B contrast",(12,8,5),750,(.54,.76,1.0))
# Verify mapping against Blender's actual camera.
for p in layout["portals"]:
    q=world_to_camera_view(scene,cam,Vector(point(p["point"])))
    assert abs(q.x*W-p["point"][0])<.1 and abs((1-q.y)*H-p["point"][1])<.1
scene.render.filepath=str(OUT)
bpy.ops.render.render(write_still=True)
(ROOT/"build/reception-pbr-provenance.json").write_text(json.dumps(provenance(),indent=2))
print("PASS new reception continuous native scale floor")
