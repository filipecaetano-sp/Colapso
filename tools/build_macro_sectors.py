"""Build five native-resolution sectors from validated prop meshes and authored layouts."""
import argparse, copy, json, math, random
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ART=Path("art")
W,H=4800,3120
CW,CH=800,780
ROOMS=("triage","pharmacy","security","generators","laboratory")
SPAWN=[2400,2740]
EXIT=[2400,150]
CELL=24

def bounds(o):
    xs,ys=zip(*o["polygon"])
    return min(xs),min(ys),max(xs),max(ys)

def grid(point): return tuple(int(v//CELL) for v in point)
def reachable(objects):
    w,h=W//CELL,H//CELL
    blocked=set()
    for o in objects:
        a,b,c,d=bounds(o)
        a-=22;b-=22;c+=22;d+=22
        for y in range(max(0,math.floor(b/CELL)),min(h,math.floor(d/CELL)+1)):
            for x in range(max(0,math.floor(a/CELL)),min(w,math.floor(c/CELL)+1)):
                if a<=x*CELL+12<c and b<=y*CELL+12<d: blocked.add((x,y))
    start=grid(SPAWN)
    assert start not in blocked
    seen={start};q=deque([start])
    while q:
        x,y=q.popleft()
        for p in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
            if 0<=p[0]<w and 0<=p[1]<h and p not in blocked and p not in seen:
                seen.add(p);q.append(p)
    return seen,blocked

def make_layout(room,base,spec):
    objects=[]
    def candidates(prefix):
        return [o for o in base["objects"] if o["name"].startswith(prefix)]
    def template(prefix):
        found=candidates(prefix)
        assert found,(room,prefix)
        return found[0]
    def place(source,x,y):
        obj=copy.deepcopy(source)
        dx,dy=x-obj["anchor"][0],y-obj["anchor"][1]
        obj["id"]=f"{room}_macro_{len(objects):03}"
        obj["anchor"]=[x,y]
        obj["polygon"]=[[round(a+dx,3),round(b+dy,3)] for a,b in obj["polygon"]]
        obj["crop_origin"]=[round(obj["crop_origin"][0]+dx,3),round(obj["crop_origin"][1]+dy,3)]
        objects.append(obj)
    def span(axis,fix,first,last):
        o=template("North wall left" if axis=="h" else "West")
        a,b,c,d=bounds(o)
        length=(c-a) if axis=="h" else (d-b)
        count=max(1,math.ceil((last-first)/length))
        step=(last-first)/count
        for i in range(count):
            center=first+(i+.5)*step
            place(o,center if axis=="h" else fix,fix if axis=="h" else center)
    door=template("Sealed service door")
    left,_,right,_=bounds(door)
    half=(right-left)*.5
    span("h",150,100,2400-half)
    span("h",150,2400+half,4700)
    place(door,*EXIT)
    span("h",2970,100,4700)
    for x in (100,4700):
        span("v",x,150,2970)
    for axis,fix,first,last in spec["walls"]:
        span(axis,fix,first,last)
    for name,points in spec["groups"]:
        found=candidates(name)
        assert found,(room,name)
        for i,(x,y) in enumerate(points):
            place(found[i%len(found)],x,y)
    seen,_=reachable(objects)
    assert grid(SPAWN) in seen
    assert grid([2400,300]) in seen,(room,"exit inaccessible")
    assert len(seen)>W//CELL*(H//CELL)*.65,(room,len(seen))
    positions=[(x,y) for y in (430,760,1200,1550,1910,2350,2600) for x in (350,760,1260,1850,2400,2950,3540,4040,4450)]
    random.Random(710+ROOMS.index(room)).shuffle(positions)
    ports=[]
    rectangles=list(map(bounds,objects))
    for point in positions:
        if grid(point) not in seen or any(a-70<point[0]<c+70 and b-70<point[1]<d+70 for a,b,c,d in rectangles): continue
        if math.dist(point,SPAWN)<300 or math.dist(point,EXIT)<200 or any(math.dist(point,p["point"])<500 for p in ports): continue
        ports.append({"point":list(point),"kind":"sewer" if len(ports)%2==0 else "duct"})
        if len(ports)==10: break
    assert len(ports)==10,(room,len(ports))
    return {"schema":1,"room_id":room,"visual_revision":room+"_macro_v1","size":[W,H],"spawn":SPAWN,"objects":objects,"portals":ports,"chunks":[]}

def bake_floor(room,spec,m):
    rng=random.Random(1200+ROOMS.index(room))
    color=tuple(spec["color"])
    im=Image.new("RGB",(W,H),(24,28,29))
    draw=ImageDraw.Draw(im)
    tile=spec["tile"]
    for y in range(150,2970,tile):
        for x in range(100,4700,tile):
            tone=rng.randint(-7,7)
            t=tuple(max(0,min(255,v+tone)) for v in color)
            r=(x,y,min(x+tile,4700),min(y+tile,2970))
            draw.rectangle(r,fill=t,outline=tuple(max(0,v-29) for v in t),width=2)
            if spec["variant"]=="ceramic":
                draw.line((x+3,y+3,r[2]-2,y+3),fill=tuple(min(255,v+10) for v in t),width=1)
    if spec["variant"]=="industrial":
        for x in (1750,3050):
            for y in range(200,2850,180):
                draw.rectangle((x,y,x+8,y+105),fill=(146,116,54))
    else:
        for x in (1970,2830):
            draw.line((x,300,x,2800),fill=(129,117,77),width=4)
    for _ in range(1600):
        x,y=rng.randrange(130,4670),rng.randrange(180,2940)
        d=rng.randrange(3,26)
        draw.line((x,y,x+d,y+rng.randrange(-4,5)),fill=tuple(max(0,v-rng.randrange(8,21)) for v in color),width=rng.choice((1,1,2)))
    grain=Image.effect_noise((W,H),10).convert("RGB")
    im=Image.blend(im,ImageChops.add(im,grain,scale=1,offset=-128),.32)
    shade=Image.new("L",(W,H),0)
    sd=ImageDraw.Draw(shade)
    for o in m["objects"]:
        if o["kind"]!="movable":
            a,b,c,d=bounds(o)
            sd.rounded_rectangle((a-12,b-12,c+12,d+20),radius=9,fill=92)
    shade=shade.filter(ImageFilter.GaussianBlur(19))
    im=Image.composite(ImageChops.multiply(im,Image.new("RGB",im.size,(110,113,115))),im,shade)
    light=Image.new("L",(600,390),0)
    ld=ImageDraw.Draw(light)
    for x,y in [(600,550),(2400,650),(4100,550),(900,1600),(2400,1650),(4000,1600),(900,2580),(2400,2650),(4000,2580)]:
        ld.ellipse(((x-480)//8,(y-380)//8,(x+480)//8,(y+380)//8),fill=rng.randrange(28,54))
    light=light.filter(ImageFilter.GaussianBlur(40)).resize((W,H),Image.Resampling.BILINEAR)
    im=Image.composite(ImageChops.add(im,Image.new("RGB",im.size,(34,31,24))),im,light)
    draw=ImageDraw.Draw(im)
    for p in m["portals"]:
        x,y=p["point"]
        if p["kind"]=="sewer":
            draw.ellipse((x-48,y-38,x+48,y+38),fill=(43,47,46),outline=(124,130,123),width=4)
            draw.ellipse((x-35,y-27,x+35,y+27),fill=(9,14,15),outline=(78,85,83),width=3)
            for dx in (-40,40): draw.ellipse((x+dx-3,y-3,x+dx+3,y+3),fill=(165,159,142))
        else:
            draw.rounded_rectangle((x-52,y-37,x+52,y+37),radius=5,fill=(57,62,61),outline=(140,143,132),width=3)
            draw.rectangle((x-42,y-27,x+42,y+27),fill=(10,15,16))
            for dy in (-25,25): draw.line((x-42,y+dy,x+42,y+dy),fill=(113,119,110),width=4)
    return im

def build(room,spec):
    base=json.loads((ART/f"{room}_generated"/f"{room}.json").read_text())
    m=make_layout(room,base,spec)
    out=ART/f"{room}_macro_generated"
    out.mkdir(parents=True,exist_ok=True)
    floor=bake_floor(room,spec,m)
    for y in range(0,H,CH):
        for x in range(0,W,CW):
            name=f"{room}_floor_{x//CW}_{y//CH}.png"
            floor.crop((x,y,x+CW,y+CH)).save(out/name,compress_level=5)
            m["chunks"].append({"path":f"res://art/{out.name}/"+name,"rect":[x,y,CW,CH]})
    preview=floor.convert("RGBA")
    for obj in sorted(m["objects"],key=lambda o:o["anchor"][1]):
        with Image.open(Path(obj["path"].replace("res://",""))) as image:
            preview.alpha_composite(image.convert("RGBA"),tuple(round(v) for v in obj["crop_origin"]))
    Path("build").mkdir(exist_ok=True)
    preview.thumbnail((1800,1170),Image.Resampling.LANCZOS)
    preview.save(f"build/{room}-macro-preview.png")
    (out/f"{room}.json").write_text(json.dumps(m,indent=2))
    print("PASS macro sector",room,len(m["objects"]),"props",len(m["chunks"]),"chunks",len(m["portals"]),"entrances",flush=True)

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("rooms",nargs="+",choices=ROOMS)
    args=parser.parse_args()
    specs=json.loads((ART/"sector_layouts.json").read_text())
    for room in args.rooms: build(room,specs[room])
