"""Original modular special-infected upper bodies, +X forward.
Arms and legs remain separate animated layers in Godot. No borrowed SAS assets.
"""
import bpy, runpy, math
from pathlib import Path
factory=runpy.run_path(str(Path(__file__).with_name("medical_models.py")))
material,box,cyl=(factory[k] for k in ("material","box","cyl"))

PROFILES={
    # torso width, depth, head scale, complexion, clothing, special anatomy
    "brute":(1.00,.68,1.10,(.34,.39,.27),(.19,.20,.16),"muscle"),
    "spitter":(.62,.47,.85,(.32,.39,.23),(.27,.29,.19),"throat"),
    "charger":(.89,.57,.98,(.37,.32,.25),(.21,.17,.13),"asymmetry"),
    "shielded":(.84,.58,.94,(.32,.34,.27),(.12,.16,.16),"armor"),
    "bloater":(1.06,.87,.92,(.45,.44,.23),(.25,.24,.15),"swollen"),
    "regenerator":(.72,.52,.97,(.33,.40,.32),(.18,.24,.20),"nodules"),
    "frostguard":(.87,.58,1.02,(.31,.40,.44),(.16,.24,.28),"frost"),
}
def ellipsoid(name,pos,size,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=32,ring_count=20,location=pos,radius=1)
    obj=bpy.context.object
    obj.name=name
    obj.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.data.materials.append(mat)
    for p in obj.data.polygons: p.use_smooth=True
    return obj

def make(kind):
    width,depth,headscale,skincolor,clothcolor,feature=PROFILES[kind]
    skin=material("mottled infected skin",skincolor,0,.68,.28)
    cloth=material("worn woven clothing",clothcolor,0,.91,.24)
    seam=material("frayed dark fabric",tuple(c*.55 for c in clothcolor),0,.9,.25)
    hair=material("short coarse hair",(.075,.064,.046),0,.86,.23)
    bone=material("pale weathered tissue",(.49,.46,.32),0,.67,.15)
    metal=material("scuffed steel plates",(.21,.26,.25),.68,.44,.22)
    rubber=material("aged protective rubber",(.068,.079,.074),.1,.8,.2)
    pale=material("cold mineral growth",(.43,.67,.75),.13,.36,.16)
    growth=material("olive growth",(.45,.52,.20),0,.58,.27)
    dark=material("eye and mouth shadow",(.055,.047,.039),0,.85,.2)
    def E(n,p,s,m): return ellipsoid(n,p,s,m)
    def B(n,p,s,m,b=.022): return box(n,p,s,m,b)
    # Torso lies in the XY plane, head to +X; different masses preserve silhouettes.
    E("ribcage",(-.10,0,.24),(depth*.73,width*.48,.23),cloth)
    E("lower back",(-depth*.62,0,.16),(depth*.32,width*.37,.16),cloth)
    for side in (-1,1):
        E("shoulder",(.12,side*width*.40,.24),(.21,width*.19,.21),skin)
        E("torn sleeve",(-.02,side*width*.36,.33),(.17,width*.15,.14),cloth)
        B("fabric seam",(-depth*.45,side*width*.25,.32),(.26,.027,.019),seam,.005)
    E("neck",(.31,0,.27),(.14,.13,.15),skin)
    hx=.49
    E("skull",(hx,0,.37),(.205*headscale,.165*headscale,.17*headscale),skin)
    E("jaw",(hx+.12,0,.30),(.10*headscale,.12*headscale,.09),skin)
    E("crown hair",(hx-.055,0,.48),(.155*headscale,.135*headscale,.064),hair)
    for side in (-1,1):
        E("ear",(hx-.015,side*.158*headscale,.34),(.052,.038,.064),skin)
        E("brow",(hx+.13,side*.065,.424),(.042,.043,.028),bone)
        E("eye socket",(hx+.16,side*.065,.40),(.023,.025,.018),dark)
    E("nose",(hx+.194,0,.397),(.038,.035,.035),skin)
    if feature=="muscle":
        for side in (-1,1):
            E("heavy trapezius",(.045,side*.31,.39),(.23,.24,.19),skin)
            E("torn shoulder fabric",(-.14,side*.32,.43),(.13,.18,.07),seam)
    elif feature=="throat":
        E("enlarged throat",(.32,0,.39),(.19,.19,.15),growth)
        for side in (-1,1):
            E("salivary swelling",(.45,side*.13,.35),(.10,.065,.09),growth)
    elif feature=="asymmetry":
        E("enlarged left shoulder",(.12,-width*.48,.32),(.29,.24,.23),skin)
        B("torn work strap",(-.15,.14,.46),(.39,.07,.05),seam)
    elif feature=="armor":
        B("carrier",(-.08,0,.45),(.50,.65,.16),rubber,.065)
        for side in (-1,1):
            B("plate",(-.10,side*.17,.55),(.41,.28,.09),metal,.036)
            B("shoulder guard",(.12,side*.38,.37),(.25,.15,.12),metal)
        B("protective crown",(hx-.04,0,.50),(.30,.29,.12),metal,.065)
    elif feature=="swollen":
        E("swollen abdomen",(-.23,0,.36),(.49,.49,.27),growth)
        for i,(x,y) in enumerate([(-.30,-.25),(-.12,.25),(-.46,.13),(.04,-.13)]):
            E("raised nodule",(x,y,.53),(.09,.08,.08),skin)
    elif feature=="nodules":
        for x,y in [(-.32,-.14),(-.18,.17),(.01,-.19),(.12,.14)]:
            E("regenerative nodule",(x,y,.45),(.10,.075,.09),growth)
    elif feature=="frost":
        for side in (-1,1):
            for i in range(3):
                E("frost encrustation",(-.23+i*.14,side*(.21+i*.025),.44),(.085,.07,.065),pale)
        E("pale crown",(hx-.07,0,.48),(.14,.12,.07),pale)
