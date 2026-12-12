"""Deterministic projected environment art. CPU-only, no runtime nodes for clutter.
Original geometric accessories and hand-authored surface details, baked into the
existing native streaming chunks. Original collision shapes and routes are immutable.
"""
import argparse, copy, hashlib, json, math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

ROOT=Path(".")
CATALOG=Path("art/environment_detail_catalog.json")
REVISION="environment_foundry_v1"
ROOMS=("reception","triage","pharmacy","security","generators","ward","laboratory")
W,H=4800,3120
PALETTES={"olive":(109,114,82),"medical":(114,145,140),"industrial":(144,114,65),"lab":(96,135,151)}
STEEL=(115,125,127)
BLACK=(35,40,39)
PAPER=(184,179,151)
RED=(149,63,48)
WHITE=(173,184,176)

def rgb(c,f=1):
    return tuple(max(0,min(255,round(v*f))) for v in c[:3])

def stable(value):
    return int(hashlib.sha256(str(value).encode()).hexdigest()[:16],16)

def rect(entry):
    xs,ys=zip(*entry["polygon"])
    return min(xs),min(ys),max(xs),max(ys)

def safe_point(point,boxes,protected,pad):
    x,y=point
    return (140+pad<x<W-140-pad and 180+pad<y<H-180-pad
            and not any(a-pad<x<c+pad and b-pad<y<d+pad for a,b,c,d in boxes)
            and all(math.dist(point,p)>pad+95 for p in protected))

def geometry_digest(m):
    data={k:m[k] for k in ("size","spawn","portals")}
    data["objects"]=[{k:v for k,v in o.items() if k not in ("path","environment_variant","environment_base_path","crop_origin","image_size","model_base_path","model_family","model_variant")} for o in m["objects"]]
    data["chunks"]=[c["rect"] for c in m["chunks"]]
    return hashlib.sha256(json.dumps(data,sort_keys=True,separators=(",",":")).encode()).hexdigest()

def directory(room):
    return Path("art")/(room+("_large_generated" if room in ("ward","reception") else "_macro_generated"))

def resource(path):
    assert path.startswith("res://art/"),path
    return Path(path[6:])

class Model:
    """Simple orthographic 3D face painter with directional face lighting.
    Coordinates are ground-projected pixels; z is visible height in the view.
    Models use layered bevel-like edge highlights, screws, panels and recesses.
    """
    def __init__(self,angle=0):
        self.angle=angle
        self.faces=[]
    def transform(self,p):
        x,y,z=p
        a=self.angle
        return x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a),z
    def face(self,points,color):
        pts=[self.transform(p) for p in points]
        # Camera looks from positive screen y; back to front.
        depth=sum(p[1]+p[2]*.34 for p in pts)/len(pts)
        self.faces.append((depth,[(p[0],p[1]-p[2]) for p in pts],color))
    def box(self,x,y,z,w,d,h,c):
        a,b=x-w/2,x+w/2
        q,r=y-d/2,y+d/2
        k=z+h
        self.face([(a,q,z),(b,q,z),(b,q,k),(a,q,k)],rgb(c,.60))
        self.face([(a,r,z),(b,r,z),(b,r,k),(a,r,k)],rgb(c,.75))
        self.face([(a,q,z),(a,r,z),(a,r,k),(a,q,k)],rgb(c,.64))
        self.face([(b,q,z),(b,r,z),(b,r,k),(b,q,k)],rgb(c,.86))
        self.face([(a,q,k),(b,q,k),(b,r,k),(a,r,k)],rgb(c,1.09))
    def cylinder(self,x,y,z,r,h,c,n=16):
        points=[(x+r*math.cos(i*math.tau/n),y+r*.78*math.sin(i*math.tau/n)) for i in range(n)]
        for i,(a,b) in enumerate(points):
            q,r2=points[(i+1)%n]
            shade=.62+.25*(1+math.cos((i+.5)*math.tau/n))*.5
            self.face([(a,b,z),(q,r2,z),(q,r2,z+h),(a,b,z+h)],rgb(c,shade))
        self.face([(a,b,z+h) for a,b in points],rgb(c,1.14))
    def render(self,size=112):
        aa=3
        center=(size/2,size*.65)
        im=Image.new("RGBA",(size*aa,size*aa))
        shadow=Image.new("L",im.size,0)
        d=ImageDraw.Draw(shadow)
        pts=[p for _,points,_ in self.faces for p in points]
        xs=[p[0] for p in pts]; ys=[p[1] for p in pts]
        w=max(5,max(xs)-min(xs)); h=max(4,min(18,(max(ys)-min(ys))*.35))
        d.ellipse(((center[0]-w*.56)*aa,(center[1]-h*.35)*aa,(center[0]+w*.56)*aa,(center[1]+h*.65)*aa),fill=100)
        tint=Image.new("RGBA",im.size,(10,15,15,0))
        tint.putalpha(shadow.filter(ImageFilter.GaussianBlur(2.2*aa)))
        im.alpha_composite(tint)
        d=ImageDraw.Draw(im)
        for _,points,color in sorted(self.faces,key=lambda item:item[0]):
            p=[((center[0]+x)*aa,(center[1]+y)*aa) for x,y in points]
            d.polygon(p,fill=(*color,255))
            d.line(p+[p[0]],fill=(*rgb(color,.77),255),width=max(1,aa//2))
        return im.resize((size,size),Image.Resampling.LANCZOS)

def accessory(kind,palette,variant=0):
    c=PALETTES[palette]
    a=(variant%8)*math.pi/4+.14
    m=Model(a)
    if kind in ("case","toolbox","medkit","carton","medicine"):
        cc=RED if kind=="medkit" else (PAPER if kind in ("carton","medicine") else c)
        w,d,h=(42,24,11) if kind in ("case","toolbox") else (29,21,8)
        m.box(0,0,0,w,d,h,cc)
        m.box(0,0,h,w+2,d+2,2,rgb(cc,1.16))
        for x in (-w*.35,w*.35):
            m.box(x,0,h+2,2,d,1,STEEL if kind!="carton" else rgb(cc,.72))
            m.box(x,d/2,h*.45,5,2,4,BLACK)
        m.box(0,0,h+3,w*.43,d*.40,1,WHITE if kind=="medkit" else rgb(cc,.76))
        if kind=="medkit":
            m.box(0,0,h+4,12,4,1,RED);m.box(0,0,h+4,4,12,1,RED)
        elif kind=="toolbox":
            m.box(0,0,h+4,13,3,3,BLACK)
        else:
            for i in range(3):m.box(-5+i*5,0,h+4,2,8,1,BLACK)
    elif kind in ("bottle","vial","sample","canister","fuse"):
        cc=(82,139,150) if kind in ("vial","sample") else c
        for i in range(2 if kind in ("vial","sample","fuse") else 1):
            x=(i-.5)*12 if kind in ("vial","sample","fuse") else 0
            radius=5 if kind in ("vial","sample","fuse") else 10
            m.cylinder(x,0,0,radius,12,cc)
            m.cylinder(x,0,4,radius+.3,4,PAPER)
            m.cylinder(x,0,12,radius*.67,4,STEEL if kind=="fuse" else BLACK)
            if kind=="canister":m.box(x,0,16,12,5,3,BLACK)
    elif kind in ("radio","magazine"):
        m.box(0,0,0,18,34,7,BLACK if kind=="radio" else STEEL)
        m.box(0,-5,7,13,12,2,c)
        for y in (5,9,13):m.box(0,y,7,13,1,1,STEEL)
        if kind=="radio":
            m.box(6,-19,1,2,14,2,BLACK)
            m.cylinder(-5,-12,9,2,3,STEEL)
    elif kind=="helmet":
        for z,r in ((0,15),(3,15),(6,13),(9,10),(12,6)):
            m.cylinder(0,0,z,r,3,c)
        m.box(0,12,0,25,5,3,BLACK)
    elif kind=="cone":
        m.box(0,0,0,24,24,2,BLACK)
        for z,r in ((2,9),(6,7),(10,5),(14,3)):
            m.cylinder(0,0,z,r,4,RED if z!=10 else WHITE)
    elif kind in ("clipboard","document","mask","bandage","tape"):
        cc=WHITE if kind in ("mask","bandage") else PAPER
        m.box(0,0,0,23,31,1,cc)
        if kind=="clipboard":
            m.box(0,-13,1,12,4,2,STEEL)
        for y in (-7,-2,3,8):
            m.box(0,y,1,15 if y!=8 else 10,1,1,rgb(cc,.62))
        if kind=="tape":m.box(0,0,2,26,5,1,RED)
        if kind=="bandage":m.cylinder(6,4,1,6,5,WHITE)
    elif kind in ("bag","cable"):
        if kind=="bag":
            for x,y,r in ((-5,0,13),(5,3,12),(0,-8,10)):
                m.cylinder(x,y,0,r,5,rgb(c,.58))
            m.box(0,-12,5,12,3,2,BLACK)
        else:
            for i in range(16):
                p=i*math.tau/16
                m.cylinder(14*math.cos(p),10*math.sin(p),0,3,3,BLACK,10)
            m.box(14,12,0,8,3,3,STEEL)
    elif kind=="wrench":
        m.box(0,0,0,5,30,3,STEEL)
        m.cylinder(0,-15,0,7,3,STEEL)
        m.cylinder(0,-15,3,3,1,BLACK)
        m.box(-5,15,0,5,8,3,STEEL);m.box(5,15,0,5,8,3,STEEL)
    else:
        raise ValueError("Unknown environment model "+kind)
    return m.render()

def finish_prop(image,palette,variant):
    """Material grading and edge wear, with exactly unchanged alpha and size."""
    im=image.convert("RGBA")
    alpha=im.getchannel("A")
    color=im.convert("RGB")
    tint=PALETTES[palette]
    factors=(.88,1.03,1.12)
    factor=factors[variant%3]
    tables=[]
    for v in tint:
        tables.extend(max(0,min(255,round(i*factor+(v-120)*.12))) for i in range(256))
    result=color.point(tables)
    # Subtle edge definition on existing geometry, not a new silhouette.
    sharp=result.filter(ImageFilter.UnsharpMask(radius=1.2,percent=100,threshold=3))
    result=Image.blend(result,sharp,.42).convert("RGBA")
    result.putalpha(alpha)
    return result

def floor_detail(im,m,spec,room):
    rng=random.Random(stable(room+REVISION))
    boxes=[rect(o) for o in m["objects"]]
    protected=[m["spawn"],[2400,150]]+[p["point"] for p in m["portals"]]
    accent=tuple(spec["accent"])
    marks=Image.new("RGBA",im.size)
    draw=ImageDraw.Draw(marks)
    # Paint faded sector zoning and warning lanes. Keep portals unobscured.
    for y in (560,1460,2480):
        for x in (850,2400,3950):
            if not safe_point((x,y),boxes,protected,95):continue
            draw.rounded_rectangle((x-82,y-42,x+82,y+42),radius=8,outline=(*accent,108),width=4)
            for k in range(-60,61,20):
                draw.line((x+k,y+28,x+k+11,y+39),fill=(*accent,125),width=4)
    # Scuffs, hairline fractures and dirty irregular footprints.
    for _ in range(750):
        x,y=rng.randrange(190,W-190),rng.randrange(220,H-220)
        if not safe_point((x,y),boxes,protected,12):continue
        dx,dy=rng.randint(5,25),rng.randint(-8,8)
        draw.line((x,y,x+dx,y+dy,x+dx+5,y+dy+3),fill=(16,22,21,rng.randint(28,90)),width=rng.choice((1,2)))
    for _ in range(45):
        x,y=rng.randrange(230,W-230),rng.randrange(260,H-260)
        if not safe_point((x,y),boxes,protected,58):continue
        rw,rh=rng.randint(18,43),rng.randint(8,22)
        draw.ellipse((x-rw,y-rh,x+rw,y+rh),fill=(24,30,26,rng.randint(20,42)))
        for k in range(5):
            dx,dy=rng.randint(-rw,rw),rng.randint(-rh,rh)
            draw.ellipse((x+dx-4,y+dy-2,x+dx+4,y+dy+2),fill=(27,34,29,55))
    im.alpha_composite(marks)
    draw=ImageDraw.Draw(im,"RGBA")
    # Signage is ground-painted so it is never another collider or node.
    try:font=ImageFont.truetype("DejaVuSans-Bold.ttf",27)
    except OSError:font=ImageFont.load_default()
    labels=0
    for x,y in ((650,2780),(1500,620),(2400,2130),(4050,2780),(3800,600),(2400,780),(850,1800),(3900,1800)):
        if not safe_point((x,y),boxes,protected,110):continue
        label=spec["labels"][labels%len(spec["labels"])]
        draw.text((x,y),label,font=font,anchor="mm",fill=(*accent,175))
        labels+=1
    # Theme-specific clusters beside existing furniture, plus scattered floor detail.
    # 12-48px wide accessories are walk-over clutter, never fake cover.
    sprites={(kind,v):accessory(kind,spec["palette"],v) for kind in spec["types"] for v in range(3)}
    placements=[]
    centers=[]
    for y in range(310,H-300,185):
        for x in range(280,W-280,185):
            p=(x+rng.randint(-65,65),y+rng.randint(-65,65))
            if safe_point(p,boxes,protected,65):centers.append(p)
    rng.shuffle(centers)
    for center in centers[:68]:
        for _ in range(rng.choice((2,3,3,4))):
            p=(center[0]+rng.randint(-60,60),center[1]+rng.randint(-36,36))
            if not safe_point(p,boxes,protected,30) or any(math.dist(p,q[:2])<23 for q in placements):continue
            kind=spec["types"][len(placements)%len(spec["types"])]
            v=rng.randrange(3)
            sprite=sprites[kind,v]
            im.alpha_composite(sprite,(round(p[0]-sprite.width/2),round(p[1]-sprite.height*.65)))
            placements.append((*p,kind,v))
    assert len(placements)>=35,(room,len(placements))
    return placements,labels

def changed_fraction(a,b,threshold=12):
    channels=ImageChops.difference(a.convert("RGB"),b.convert("RGB")).split()
    maximum=ImageChops.lighter(ImageChops.lighter(channels[0],channels[1]),channels[2])
    return sum(maximum.histogram()[threshold:])/(a.width*a.height)

def composite(floor,m):
    image=floor.copy()
    for o in sorted(m["objects"],key=lambda e:e["anchor"][1]):
        with Image.open(resource(o["path"])) as sprite:
            image.alpha_composite(sprite.convert("RGBA"),tuple(round(v) for v in o["crop_origin"]))
    return image

def build(room,spec):
    out=directory(room)
    path=out/(room+".json")
    m=json.loads(path.read_text())
    assert not m.get("environment_revision"),"Run on pristine validated map cache"
    assert m["size"]==[W,H] and len(m["chunks"])==24
    digest=geometry_digest(m)
    floor=Image.new("RGBA",(W,H))
    for chunk in m["chunks"]:
        x,y,w,h=chunk["rect"]
        with Image.open(resource(chunk["path"])) as tile:
            assert tile.size==(w,h)
            floor.paste(tile.convert("RGBA"),(x,y))
    before=composite(floor,m)
    placements,labels=floor_detail(floor,m,spec,room)
    # Each original furniture sprite has 3 surface finishes; preserve every
    # collision polygon, anchor, projected image extent and door slide.
    variants={}
    count=0
    for o in m["objects"]:
        name=o["name"].lower()
        if "wall" in name or name.startswith(("west","east","north","south")) or "door" in name or "console" in name or "terminal" in name:
            continue
        source=o["path"]
        variant=count%3
        key=(source,variant)
        if key not in variants:
            name="env_"+hashlib.sha256((source+str(variant)).encode()).hexdigest()[:16]+".png"
            dst=out/name
            with Image.open(resource(source)) as original:
                result=finish_prop(original,spec["palette"],variant)
                assert result.size==original.size and result.getchannel("A").tobytes()==original.convert("RGBA").getchannel("A").tobytes()
                result.save(dst,compress_level=6)
            variants[key]="res://"+dst.as_posix()
        o["environment_base_path"]=source
        o["environment_variant"]=variant
        o["path"]=variants[key]
        count+=1
    assert count>=8,(room,count)
    assert geometry_digest(m)==digest,"Physical map changed"
    for chunk in m["chunks"]:
        x,y,w,h=chunk["rect"]
        floor.crop((x,y,x+w,y+h)).convert("RGB").save(resource(chunk["path"]),compress_level=5)
    after=composite(floor,m)
    fraction=changed_fraction(before,after,8)
    assert fraction>.002,(room,fraction)
    m["environment_revision"]=REVISION
    m["environment_report"]={"geometry_sha256":digest,"clutter":len(placements),"furniture":count,
                             "variants":len(variants),"labels":labels,"changed_fraction":fraction,
                             "families":sorted(set(p[2] for p in placements))}
    path.write_text(json.dumps(m,indent=2))
    Path("build").mkdir(exist_ok=True)
    preview=after.copy();preview.thumbnail((1800,1170),Image.Resampling.LANCZOS)
    preview.convert("RGB").save("build/"+room+"-environment-preview.png")
    # Full native detail, centered on entry area; compare with actual cached art.
    x,y=m["spawn"]; y=min(H-360,max(360,y));x=min(W-640,max(640,x))
    box=(x-640,y-360,x+640,y+360)
    panel=Image.new("RGB",(2560,720))
    panel.paste(before.crop(box).convert("RGB"),(0,0))
    panel.paste(after.crop(box).convert("RGB"),(1280,0))
    panel.save("build/"+room+"-environment-comparison.png")
    if room=="reception":
        after.convert("RGB").save("build/reception-large-composite.png")
        preview.save("build/reception-large-preview.png")
        # Existing immutable comparison remains valid, update its current half.
        prior=Image.open("build/reception-opening-comparison.png").convert("RGB")
        prior.paste(after.crop(box).convert("RGB"),(1280,0))
        prior.save("build/reception-opening-comparison.png")
    else:
        suffix="-large-preview.png" if room=="ward" else "-macro-preview.png"
        preview.save("build/"+room+suffix)
    print("PASS environment",room,m["environment_report"],flush=True)
    return m["environment_report"]

def validate():
    report={}
    for room in ROOMS:
        m=json.loads((directory(room)/(room+".json")).read_text())
        assert m["environment_revision"]==REVISION
        details=m["environment_report"]
        assert details["geometry_sha256"]==geometry_digest(m)
        assert details["clutter"]>=35 and details["furniture"]>=8 and details["changed_fraction"]>.002
        assert len(details["families"])>=5
        for o in m["objects"]:
            assert resource(o["path"]).is_file(),o["path"]
            if "environment_base_path" in o:
                with Image.open(resource(o["path"])) as a,Image.open(resource(o["environment_base_path"])) as b:
                    assert a.size==b.size and a.convert("RGBA").getchannel("A").tobytes()==b.convert("RGBA").getchannel("A").tobytes()
        for c in m["chunks"]:
            with Image.open(resource(c["path"])) as im:
                assert im.size==tuple(c["rect"][2:])
                im.verify()
        report[room]=details
    Path("build/environment-report.json").write_text(json.dumps(report,indent=2))
    print("PASS seven decorated production sectors, unchanged geometry, native chunks and material variants")

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--validate-only",action="store_true")
    args=parser.parse_args()
    catalog=json.loads(CATALOG.read_text())
    assert catalog["revision"]==REVISION and set(catalog["sectors"])==set(ROOMS)
    if not args.validate_only:
        for room in ROOMS:build(room,catalog["sectors"][room])
        # A native-scale accessory atlas demonstrates every model family.
        types=sorted({kind for spec in catalog["sectors"].values() for kind in spec["types"]})
        sheet=Image.new("RGB",(6*150,math.ceil(len(types)/6)*144),(59,65,64))
        draw=ImageDraw.Draw(sheet)
        for i,kind in enumerate(types):
            sprite=accessory(kind,"industrial",i%3)
            x,y=i%6*150,i//6*144
            sheet.paste(sprite,(x+19,y),sprite)
            draw.text((x+75,y+119),kind,fill=(230,228,216),anchor="mm")
        sheet.save("build/environment-library.png")
    validate()

if __name__=="__main__":main()
