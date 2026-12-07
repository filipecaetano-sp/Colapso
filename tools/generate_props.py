"""Original sprite finishing pipeline: rasterize our own SVG geometry, then
bake material grain, recessed edges, directional lighting and weathering.
No art from the reference game is used. Requires Pillow and rsvg-convert.
"""
from pathlib import Path
import hashlib
import io
import json
import math
import random
import subprocess
import xml.etree.ElementTree as ET
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[1] / "assets/art"
OUT = ART / "generated"
SPECS = {
    "crate": ("crate", "wood"), "furniture": ("furniture", "wood"),
    "barrel": ("barrel", "metal"), "cargo": ("cargo_container", "metal"),
    "barrier": ("quarantine_barrier", "concrete"), "wreck": ("wrecked_van", "metal"),
    "car": ("car", "metal"), "transformer": ("transformer", "metal"),
    "barricade": ("barricade", "wood"), "push_crate": ("large_supply_crate", "wood"),
    "bed": ("medical_bed", "fabric"), "bench": ("workbench", "metal"),
    "rack": ("storage_rack", "metal"), "desk": ("office_desk", "wood"),
    "server": ("server_rack", "metal"), "machine": ("industrial_machine", "metal"),
    "sofa": ("sofa", "fabric"), "pallet": ("cargo_pallet", "wood"),
}
LARGE = {"cargo", "wreck", "car", "push_crate", "machine", "server"}
# Single detailed sprite per specialized object. Existing 36 variants remain.
SPECIAL = {"tool_cabinet":("tool_cabinet","metal"),"engine_lift":("engine_lift","metal"),"checkout":("checkout","wood"),"retail_shelf":("retail_shelf","metal"),"surgical_table":("surgical_table","metal"),"med_cart":("med_cart","metal"),"relay_panel":("relay_panel","metal"),"turbine":("turbine","metal"),"security_console":("security_console","metal"),"weapon_locker":("weapon_locker","metal"),"lab_station":("lab_station","metal"),"containment_pod":("containment_pod","metal")}

def clamp(x):
    return max(0, min(255, round(x)))

def raster(source, longest):
    root = ET.parse(source).getroot()
    view = root.get("viewBox")
    if view:
        _, _, w, h = map(float, view.replace(",", " ").split())
    else:
        w = float(root.get("width", "256").removesuffix("px"))
        h = float(root.get("height", "256").removesuffix("px"))
    width, height = max(1, round(w * longest / max(w,h))), max(1, round(h * longest / max(w,h)))
    data = subprocess.check_output(["rsvg-convert","-w",str(width),"-h",str(height),str(source)])
    return Image.open(io.BytesIO(data)).convert("RGBA")

def noise_field(w,h,seed,unit):
    rng = random.Random(seed)
    nw, nh = max(2,w//unit+2), max(2,h//unit+2)
    img = Image.new("L",(nw,nh))
    img.putdata([rng.randrange(0,256) for _ in range(nw*nh)])
    return img.resize((w,h),Image.Resampling.BICUBIC)

def finish(source, material, seed, worn):
    rng = random.Random(seed)
    w,h=source.size
    alpha=source.getchannel("A")
    # A blurred luminance field supplies a subtle embossed bevel based on
    # the authored panels and seams, without inventing a new silhouette.
    lum=source.convert("L").filter(ImageFilter.GaussianBlur(1.4))
    blurred_alpha=alpha.filter(ImageFilter.GaussianBlur(3.0))
    coarse=noise_field(w,h,seed,42).load()
    grain=noise_field(w,h,seed+1,7).load()
    lp, ap=lum.load(),blurred_alpha.load()
    original=source.load()
    out=Image.new("RGBA",(w,h))
    pixels=out.load()
    for y in range(h):
        for x in range(w):
            r,g,b,a=original[x,y]
            if a==0:
                continue
            noise=(coarse[x,y]-128)/128
            fine=(grain[x,y]-128)/128
            edge=(lp[max(0,x-2),max(0,y-2)]-lp[min(w-1,x+2),min(h-1,y+2)])*0.14
            ambient=(ap[x,y]/255-1)*15
            light=6-12*y/max(1,h-1)-6*x/max(1,w-1)
            wear=max(0,noise-0.12)*(22 if worn else 10)
            detail=noise*(9 if worn else 5)+fine*6+rng.uniform(-2,2)+edge+ambient+light
            if material=="wood":
                detail+=math.sin(y*0.49+noise*3.0)*2.6
                tint=(wear*0.65,wear*0.29,-wear*0.12)
            elif material=="metal":
                detail+=math.sin(x*1.7)*1.2
                tint=(wear*0.8,-wear*0.13,-wear*0.42)
            elif material=="fabric":
                detail+=math.sin(x*1.5)*math.sin(y*1.7)*1.8
                tint=(wear*0.18,wear*0.08,-wear*0.17)
            else:
                detail+=fine*4
                tint=(wear*0.24,wear*0.19,-wear*0.12)
            pixels[x,y]=(clamp(r+detail+tint[0]),clamp(g+detail+tint[1]),clamp(b+detail+tint[2]),a)
    # Fine material-specific scuffs, clipped to an eroded silhouette.
    scratches=Image.new("RGBA",(w,h))
    d=ImageDraw.Draw(scratches)
    for _ in range((105 if worn else 35)):
        x,y=rng.randrange(w),rng.randrange(h)
        length=rng.randint(3,max(4,w//18))
        dy=rng.randint(-3,3) if material=="wood" else rng.randint(-length//3,length//3)
        color=(208,207,184,rng.randint(20,52)) if rng.random()<0.55 else (35,28,22,rng.randint(20,62))
        d.line([(x,y),(min(w-1,x+length),max(0,min(h-1,y+dy)))],fill=color,width=1 if material=="fabric" else rng.choice([1,1,2]))
    mask=alpha.filter(ImageFilter.MinFilter(5))
    scratches.putalpha(ImageChops.multiply(scratches.getchannel("A"),mask))
    out=Image.alpha_composite(out,scratches)
    out.putalpha(alpha)
    assert out.getchannel("A").tobytes()==source.getchannel("A").tobytes()
    return out

def decal(kind,seed):
    rng=random.Random(seed)
    n=256
    layer=Image.new("RGBA",(n,n))
    draw=ImageDraw.Draw(layer)
    if kind=="crack":
        points=[(18,110)]
        for i in range(8):
            x=18+(i+1)*27
            y=max(35,min(214,points[-1][1]+rng.randint(-24,24)))
            points.append((x,y))
        draw.line(points,fill=(23,29,26,140),width=3)
        draw.line([(x,y+2) for x,y in points],fill=(152,153,135,67),width=1)
        for x,y in points[1:-1]:
            draw.line([(x,y),(x+rng.randint(-15,18),y+rng.randint(18,42)),(x+rng.randint(14,30),y+rng.randint(42,62))],fill=(34,40,34,90),width=1)
    elif kind=="papers":
        for _ in range(7):
            x,y=rng.randint(28,184),rng.randint(26,184)
            w,h=rng.randint(12,40),rng.randint(16,45)
            skew=rng.randint(-8,8)
            draw.polygon([(x+2,y+3),(x+w+2,y+skew+3),(x+w+2,y+h+3),(x+2,y+h-skew+3)],fill=(18,22,18,75))
            draw.polygon([(x,y),(x+w,y+skew),(x+w,y+h),(x,y+h-skew)],fill=(167,165,141,rng.randint(92,169)))
            for j in range(3):
                draw.line([(x+3,y+6+j*5),(x+w-3,y+6+j*5+skew)],fill=(72,78,68,90),width=1)
    elif kind=="tracks":
        for x in (75,167):
            for y in range(20,237,13):
                a=round(87*math.sin(math.pi*y/256))
                draw.line([(x-15,y),(x+15,y+5)],fill=(35,38,32,a),width=5)
    else:
        for _ in range(70):
            x,y=rng.randint(20,236),rng.randint(20,236)
            fade=max(0,1-math.hypot(x-128,y-128)/130)
            size=rng.randint(2,11)
            draw.ellipse((x-size,y-size,x+size,y+size),fill=(54,45,31,round(rng.randint(15,100)*fade)))
        layer=layer.filter(ImageFilter.GaussianBlur(1.8))
    return layer

def contact_shadow():
    mask=Image.new("L",(256,256))
    d=ImageDraw.Draw(mask)
    d.rounded_rectangle((39,43,218,218),radius=20,fill=157)
    mask=mask.filter(ImageFilter.GaussianBlur(15))
    img=Image.new("RGBA",(256,256),(12,16,14,0))
    img.putalpha(mask)
    return img

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text()) if manifest.exists() else {}
    outputs={}
    # Fail fast with the actual filename instead of discovering malformed SVG
    # after minutes of rasterization.
    for stem,_ in list(SPECS.values())+list(SPECIAL.values()):
        source=ART/(stem+".svg")
        try:
            ET.parse(source)
        except ET.ParseError as error:
            raise ValueError(f"Invalid original SVG: {source}: {error}") from error
    for index,(kind,(stem,material)) in enumerate(SPECS.items()):
        source=ART/(stem+".svg")
        image=raster(source,512 if kind in LARGE else 384)
        for variant in range(2):
            name=f"prop_{kind}_{variant}.png"
            outputs[name]=(finish(image,material,3700+index*31+variant*7,bool(variant)),str(source.relative_to(ART.parent.parent)),"original SVG rasterized; directional relief, material grain and clipped wear")
    for index,kind in enumerate(("crack","papers","tracks","grime")):
        outputs[f"decal_{kind}.png"]=(decal(kind,37100+index*13),"tools/generate_props.py","original transparent environmental decal")
    outputs["prop_contact_shadow.png"]=(contact_shadow(),"tools/generate_props.py","original soft contact shadow")
    for index,(kind,(stem,material)) in enumerate(SPECIAL.items()):
        source=ART/(stem+".svg")
        image=raster(source,512)
        outputs[f"theme_{kind}.png"]=(finish(image,material,3800+index*31,True),str(source.relative_to(ART.parent.parent)),"original themed top-down prop, raster finish")
    memory=sum(img.width*img.height*4 for img,_,_ in outputs.values())
    assert len(outputs)==53 and memory<=35*1024*1024, memory
    hashes=set()
    for name,(img,source,method) in outputs.items():
        assert img.mode=="RGBA" and img.getchannel("A").getbbox()
        path=OUT/name
        img.save(path,format="PNG",optimize=True)
        digest=hashlib.sha256(path.read_bytes()).hexdigest()
        assert digest not in hashes, name
        hashes.add(digest)
        report[name]={"source":source,"license":"Original project artwork","author":"COLAPSO","transformation":method,"sha256":digest,"width":img.width,"height":img.height}
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("RGBA budget:",memory,"bytes")
    print("PASS 0.37 forty-one original raster sprites and decals")
    print("PASS 0.38 twelve specialized raster props")

if __name__=="__main__":
    main()
