"""Original tactical equipment, aligned toward +X for the operator's aim."""
import bpy, runpy
from pathlib import Path
factory=runpy.run_path(str(Path(__file__).with_name("medical_models.py")))
material,box,cyl=(factory[k] for k in ("material","box","cyl"))

def make(kind):
    fabric=material("abrasion resistant olive fabric",(.16,.20,.15),0,.82,.25)
    dark=material("ballistic polymer",(.065,.075,.072),.12,.58,.22)
    steel=material("anodized steel",(.23,.27,.26),.75,.35,.15)
    tan=material("coyote webbing",(.32,.26,.17),0,.85,.19)
    white=material("medical canvas",(.62,.65,.58),0,.72,.16)
    red=material("medical red",(.43,.055,.04),0,.65,.12)
    def B(name,p,s,m,b=.018): return box(name,p,s,m,b)
    if kind.startswith("class_"):
        # Back/shoulder harness, front facing right in the raster.
        B("main pack",(-.19,0,.14),(.35,.63,.22),fabric,.045)
        for y in (-.28,.28):
            B("shoulder strap",(.13,y,.09),(.52,.10,.09),tan,.022)
            B("buckle",(.26,y,.15),(.11,.12,.06),steel,.009)
        if kind=="class_assault":
            for y in (-.19,0,.19):
                B("magazine pouch",(-.17,y,.31),(.30,.15,.13),tan,.022)
                B("retention flap",(-.08,y,.39),(.11,.14,.035),dark,.009)
        elif kind=="class_medic":
            B("medical pouch",(-.18,0,.33),(.35,.49,.16),white,.03)
            B("red marking",(-.18,0,.416),(.20,.065,.012),red,.003)
            B("red marking",(-.18,0,.418),(.065,.20,.012),red,.003)
            B("side medical case",(-.19,.36,.16),(.25,.15,.18),fabric)
        elif kind=="class_heavy":
            for y in (-.18,.18):
                B("reinforced ammunition case",(-.19,y,.33),(.34,.27,.18),dark,.024)
                for x in (-.29,-.09):
                    B("reinforcement",(x,y,.43),(.055,.27,.035),steel,.006)
            B("radio",(-.15,.38,.21),(.25,.15,.28),dark)
        else: raise ValueError(kind)
    elif kind=="vest":
        B("ballistic carrier",(0,0,.10),(.43,.61,.20),fabric,.06)
        for y in (-.18,.18):
            B("ceramic plate",(0,y,.24),(.36,.25,.13),dark,.035)
        for y in (-.23,0,.23):
            B("pouch",(.17,y,.31),(.19,.17,.12),tan,.023)
        for x in (-.13,.10):
            for y in (-.23,0,.23):
                B("webbing",(x,y,.32),(.055,.16,.026),tan,.004)
    elif kind=="helmet":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,radius=.31,location=(0,0,.22))
        shell=bpy.context.object
        shell.name="ballistic shell"
        shell.scale=(1,.94,.78)
        shell.data.materials.append(dark)
        for p in shell.data.polygons: p.use_smooth=True
        B("front mount",(.29,0,.26),(.11,.15,.11),steel,.018)
        for y in (-.29,.29):
            B("side rail",(-.03,y,.20),(.27,.065,.105),steel,.012)
            B("ear protection",(-.11,y,.18),(.16,.08,.17),dark,.022)
        B("rear counterweight",(-.30,0,.20),(.12,.24,.13),fabric,.024)
    elif kind=="boots":
        B("sole",(0,0,.065),(.65,.27,.13),dark,.045)
        B("boot upper",(-.04,0,.20),(.54,.24,.20),fabric,.05)
        B("reinforced toe",(.24,0,.18),(.19,.25,.18),dark,.045)
        for x in (-.17,-.08,.01,.10):
            B("lace",(x,0,.315),(.032,.19,.023),tan,.005)
        for x in (-.25,-.12,.01,.14,.27):
            B("sole tread",(x,0,.02),(.07,.27,.045),dark,.006)
    else: raise ValueError("Unknown tactical model "+kind)
