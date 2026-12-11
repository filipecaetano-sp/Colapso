"""Build a large authored ward from the original prop library and native baked floor."""
import json, copy, math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT=Path("art")
source=ROOT/"ward_generated"
out=ROOT/"reception_large_generated"
out.mkdir(parents=True,exist_ok=True)
layout=json.loads((ROOT/"large_reception_layout.json").read_text())
base=json.loads((source/"ward.json").read_text())
legacy=json.loads((ROOT/"generated/reception.json").read_text())
security=json.loads((ROOT/"security_generated/security.json").read_text())
W,H=layout["size"]
CW,CH=layout["chunk"]
entries=[]
def template(name):
    return next(o for catalog in (base,legacy,security) for o in catalog["objects"] if o["name"]==name)
def place(name,x,y):
    obj=copy.deepcopy(template(name))
    dx=x-obj["anchor"][0]; dy=y-obj["anchor"][1]
    obj["id"]="reception_large_%03d"%len(entries)
    obj["anchor"]=[x,y]
    obj["polygon"]=[[round(a+dx,3),round(b+dy,3)] for a,b in obj["polygon"]]
    obj["crop_origin"]=[round(obj["crop_origin"][0]+dx,3),round(obj["crop_origin"][1]+dy,3)]
    entries.append(obj)
def span(name,first,last,fixed,horizontal):
    o=template(name)
    axis=0 if horizontal else 1
    a=[p[axis] for p in o["polygon"]]
    length=max(a)-min(a)
    n=max(1,math.ceil((last-first)/length))
    step=(last-first)/n
    for i in range(n):
        mid=first+(i+.5)*step
        place(name,mid if horizontal else fixed,fixed if horizontal else mid)
# Outer wall is closed; the only service exit is at the far end.
for side in (100,4700):
    span("West-2.95",150,2970,side,False)
for y in (150,2970):
    if y==150:
        span("North wall left",100,2310,y,True)
        span("North wall right",2490,4700,y,True)
        place("Sealed service door",2400,y)
    else:
        span("South wall left",100,4700,y,True)
# Authored interconnected wings, not repeated arenas.
for y in (1200,1950):
    for a,b in ((100,950),(1300,1900),(2900,3500),(3850,4700)):
        span("North wall left",a,b,y,True)
for x in (1900,2900):
    for a,b in ((150,800),(1050,1200),(1950,2160)):
        span("West-2.95",a,b,x,False)
for name,x,y in [
    ("Reception desk",2140,2190),("Reception desk",2670,2190),
    ("Waiting bench",1890,2500),("Waiting bench",3000,2600),
    ("Medical crate",2140,2830),("Emergency cart",2690,2810),
    ("Armory metal cabinet",1740,2680),("Supply crate",3060,2780),
    ("Wheelchair",1670,2420),("Medical cabinet",3150,2310),
    ("Reception desk",900,2250),("Waiting bench",620,2600),("Waiting bench",1260,2600),
    ("Medical crate",1150,2410),("Emergency cart",610,2240),
    ("Armory metal cabinet",3500,2150),("Armory metal cabinet",4010,2150),
    ("Supply crate",3500,2750),("Supply crate",4200,2690),("Security control desk",3850,2310),
    ("Reception desk",1000,960),("Waiting bench",650,780),("Waiting bench",1350,780),
    ("Medical cabinet",700,420),("Medical supply trolley",1350,520),
    ("Reception desk",3760,950),("Waiting bench",3450,770),("Waiting bench",4100,770),
    ("Supply cabinet",4300,390),("Emergency cart",3400,450),
    ("Medical crate",1600,1500),("Supply crate",3180,1520),
    ("Medical cabinet",1800,420),("Medical cabinet",3000,420)
]:
    place(name,x,y)
# Keep portal positions and arrival clear of physical geometry.
for point in [layout["spawn"]]+[p["point"] for p in layout["portals"]]:
    for o in entries:
        xs,ys=zip(*o["polygon"])
        assert not(min(xs)-24<point[0]<max(xs)+24 and min(ys)-24<point[1]<max(ys)+24),(point,o["name"])
chunks=[]
with Image.open("build/reception-large-floor.png") as im:
    assert im.size==(W,H)
    floor=im.convert("RGBA")
shadow=Image.new("L",(W,H),0); draw=ImageDraw.Draw(shadow)
for o in entries:
    if o["kind"]=="static":
        xs,ys=zip(*o["polygon"])
        draw.rectangle((min(xs)-4,min(ys)-3,max(xs)+4,max(ys)+3),fill=85)
layer=Image.new("RGBA",(W,H),(9,13,13,0))
layer.putalpha(shadow.filter(ImageFilter.GaussianBlur(9)))
floor.alpha_composite(layer)
for y in range(0,H,CH):
    for x in range(0,W,CW):
        name=f"reception_floor_{x//CW}_{y//CH}.png"
        floor.crop((x,y,x+CW,y+CH)).convert("RGB").save(out/name)
        chunks.append({"path":"res://art/reception_large_generated/"+name,"rect":[x,y,CW,CH]})
preview=floor.copy()
for o in sorted(entries,key=lambda e:e["anchor"][1]):
    with Image.open(Path(o["path"].replace("res://",""))) as im:
        preview.alpha_composite(im.convert("RGBA"),tuple(round(v) for v in o["crop_origin"]))
preview.convert("RGB").save("build/reception-large-composite.png")
small=preview.copy();small.thumbnail((1800,1170));small.save("build/reception-large-preview.png")
old=Image.open("art/generated/reception.png").convert("RGBA")
for o in sorted(legacy["objects"],key=lambda e:e["anchor"][1]):
    with Image.open(Path(o["path"].replace("res://",""))) as im:
        old.alpha_composite(im.convert("RGBA"),tuple(round(v) for v in o["crop_origin"]))
aligned=Image.new("RGB",(W,H),(7,10,10))
dx=round(layout["spawn"][0]-legacy["spawn"][0]);dy=round(layout["spawn"][1]-legacy["spawn"][1])
aligned.paste(old.convert("RGB"),(dx,dy))
aligned.save("build/reception-previous-aligned.png")
cx,cy=layout["spawn"];cy=min(H-360,max(360,cy))
box=(cx-640,cy-360,cx+640,cy+360)
before=aligned.crop(box);after=preview.convert("RGB").crop(box)
r,g,b=ImageChops.difference(before,after).split()
maximum=ImageChops.lighter(ImageChops.lighter(r,g),b)
fraction=sum(maximum.histogram()[24:])/(1280*720)
assert fraction>=.25, f"Opening view insufficiently changed: {fraction}"
panel=Image.new("RGB",(2560,720));panel.paste(before,(0,0));panel.paste(after,(1280,0))
panel.save("build/reception-opening-comparison.png")
manifest={"schema":3,"room_id":"reception","size":[W,H],"spawn":layout["spawn"],"visual_revision":"reception_streamed_quarantine_pbr_v2","objects":entries,"chunks":chunks,"portals":layout["portals"],"operator":legacy["operator"]}
(out/"reception.json").write_text(json.dumps(manifest,indent=2))
(out/"material_provenance.json").write_text(Path("build/reception-pbr-provenance.json").read_text())
print("PASS new opening map",len(entries),"props",len(chunks),"chunks; visible change",round(fraction*100,2),"%")
