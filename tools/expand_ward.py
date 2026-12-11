"""Build a large authored ward from the original prop library and native baked floor."""
import json, copy, math
from pathlib import Path
from PIL import Image
ROOT=Path("art")
source=ROOT/"ward_generated"
out=ROOT/"ward_large_generated"
out.mkdir(parents=True,exist_ok=True)
layout=json.loads((ROOT/"large_ward_layout.json").read_text())
base=json.loads((source/"ward.json").read_text())
W,H=layout["size"]
CW,CH=layout["chunk"]
entries=[]
def template(name):
    return next(o for o in base["objects"] if o["name"]==name)
def place(name,x,y):
    obj=copy.deepcopy(template(name))
    dx=x-obj["anchor"][0]; dy=y-obj["anchor"][1]
    obj["id"]="ward_large_%03d"%len(entries)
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
# Internal divisions with wide passages rather than isolated boxes.
for y in (1240,1880):
    for a,b in ((100,1000),(1320,2050),(2750,3480),(3800,4700)):
        span("North wall left",a,b,y,True)
for x in (2050,2750):
    for a,b in ((150,850),(1050,1240),(1880,2220),(2500,2970)):
        span("West-2.95",a,b,x,False)
# Distinct layouts by wing; one shared visual library, stable anchor and scale.
for cx,cy,kind in [(780,760,"beds"),(3670,750,"beds"),(780,2380,"beds"),(3650,2320,"supplies")]:
    if kind=="beds":
        for i,(dx,dy) in enumerate([(-310,-150),(310,-150),(-310,180),(310,180)]):
            place("Ward bed "+str(i),cx+dx,cy+dy)
        place("Medical cabinet",cx,cy-420)
        place("Medical supply trolley",cx+180,cy+365)
    else:
        for dx,dy in [(-310,-230),(310,-230),(-310,260),(310,260)]:
            place("Medical cabinet",cx+dx,cy+dy)
        place("Medical supply trolley",cx,cy+200)
# Keep portal positions and arrival clear of physical geometry.
for point in [layout["spawn"]]+[p["point"] for p in layout["portals"]]:
    for o in entries:
        xs,ys=zip(*o["polygon"])
        assert not(min(xs)-24<point[0]<max(xs)+24 and min(ys)-24<point[1]<max(ys)+24),(point,o["name"])
chunks=[]
with Image.open("build/ward-large-floor.png") as im:
    assert im.size==(W,H)
    for y in range(0,H,CH):
        for x in range(0,W,CW):
            name=f"floor_{x//CW}_{y//CH}.png"
            im.crop((x,y,x+CW,y+CH)).convert("RGB").save(out/name)
            chunks.append({"path":"res://art/ward_large_generated/"+name,"rect":[x,y,CW,CH]})
    preview=im.convert("RGBA")
# Composite preview at production resolution before downsampling the artifact only.
for o in sorted(entries,key=lambda e:e["anchor"][1]):
    with Image.open(source/Path(o["path"]).name) as im:
        preview.alpha_composite(im.convert("RGBA"),tuple(round(v) for v in o["crop_origin"]))
preview.thumbnail((1800,1170))
preview.save("build/ward-large-preview.png")
manifest={"schema":1,"room_id":"ward","size":[W,H],"spawn":layout["spawn"],"visual_revision":"ward_streamed_v1","objects":entries,"chunks":chunks,"portals":layout["portals"]}
(out/"ward.json").write_text(json.dumps(manifest,indent=2))
print("PASS large ward authored layout",len(chunks),"chunks",len(entries),"props",len(layout["portals"]),"entrances")
