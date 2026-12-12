"""Place the actual 56 cutout sprites in the seven existing production sectors.
This does not rerender actors, replace routes, or modify the approved base maps.
"""
import copy,hashlib,io,json,math,random,zipfile
from collections import deque
from pathlib import Path
from PIL import Image, ImageDraw
try:
    from .hd_prop_contract import PACK,REVISION,ROOMS,NAMES,validate_pack
    from .environment_foundry import directory,resource,rect,geometry_digest,composite,changed_fraction,W,H
except ImportError:
    from hd_prop_contract import PACK,REVISION,ROOMS,NAMES,validate_pack
    from environment_foundry import directory,resource,rect,geometry_digest,composite,changed_fraction,W,H

PPM=1600/15.8
COS=22/math.hypot(8,22)
CELL=24
# Exact semantic replacements. No substitution of active exit/console semantics.
MAPPING={
"reception":{"Reception desk":"desk","Waiting bench":"bench","Supply cabinet":"brochures","Emergency cart":"luggage_cart"},
"triage":{"Triage stretcher":"stretcher","Triage metal desk":"desk","Emergency cart":"crash_cart"},
"pharmacy":{"Pharmacy storage shelves":"shelves","Pharmacy dispensing counter":"counter","Pharmacy medical cart":"cart"},
"security":{"Armory metal cabinet":"locker","Security control desk":"desk","Supply crate":"crate"},
"generators":{"Industrial generator":"generator","Generator control console":"console"},
"ward":{"Ward bed":"bed","Medical cabinet":"shelves","Medical supply trolley":"cart"},
"laboratory":{"Research workstation":"workstation","Specimen storage cabinet":"specimen","Evidence terminal":"analyzer"},
}
MOVABLE={"luggage_cart","crash_cart","cart","wheelchair","nightstand","crate","crates","chair"}
# Preserve the art aspect ratio and ground contact. The new artwork is
# isometric rather than the steep existing orthographic camera; do not stretch.
def fitted(sprite,footprint,scale=1.0):
    w,d=footprint
    width=round(max(w,.72*w+.42*d)*scale)
    width=max(36,min(380,width))
    height=max(1,round(sprite.height*width/sprite.width))
    result=sprite.resize((width,height),Image.Resampling.LANCZOS)
    # Approximate center of the projected ground-contact diamond.
    return result,(-width*.5,-height+min(height*.25,d*.5))

def reachable(objects,spawn):
    w,h=W//CELL,H//CELL
    blocked=set()
    for o in objects:
        a,b,c,d=rect(o);a-=22;b-=22;c+=22;d+=22
        for y in range(max(0,math.floor(b/CELL)),min(h,math.floor(d/CELL)+1)):
            for x in range(max(0,math.floor(a/CELL)),min(w,math.floor(c/CELL)+1)):
                if a<=x*CELL+12<c and b<=y*CELL+12<d:blocked.add((x,y))
    start=tuple(int(v//CELL) for v in spawn)
    if start in blocked:return set()
    seen={start};q=deque([start])
    while q:
        x,y=q.popleft()
        for p in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
            if 0<=p[0]<w and 0<=p[1]<h and p not in seen and p not in blocked:
                seen.add(p);q.append(p)
    return seen

def nav_ok(m,base_reachable):
    seen=reachable(m["objects"],m["spawn"])
    required=[m["spawn"],[2400,300]]+[p["point"] for p in m["portals"]]
    return len(seen)>W//CELL*(H//CELL)*.65 and len(seen)>=base_reachable*.97 and all(tuple(int(v//CELL) for v in p) in seen for p in required)

def free_at(x,y,w,d,m):
    a,b,c,e=x-w/2,y-d/2,x+w/2,y+d/2
    if not (170<a<c<W-170 and 230<b<e<H-230):return False
    protected=[m["spawn"],[2400,150],[2400,300]]+[p["point"] for p in m["portals"]]
    # Leave combat lanes and keep spawn entrances free even for large infected.
    if any(a-175<px<c+175 and b-175<py<e+175 for px,py in protected):return False
    if 2240<x<2560:return False
    for obj in m["objects"]:
        l,t,r,bt=rect(obj)
        if a<r+90 and c>l-90 and b<bt+90 and e>t-90:return False
    return True

def candidates(m,room,name):
    seed=int(hashlib.sha256((room+name).encode()).hexdigest()[:12],16)
    rng=random.Random(seed)
    positions=[(x,y) for y in range(340,H-340,100) for x in range(320,W-320,100)]
    rng.shuffle(positions)
    # Place auxiliary equipment near furniture, not in the center of empty corridors.
    furnishings=[o["anchor"] for o in m["objects"] if o.get("model_family")]
    if furnishings:
        positions.sort(key=lambda p:abs(min(math.dist(p,q) for q in furnishings)-240))
    return positions

def write_sprite(out,name,sprite,record,footprint,anchor):
    image,offset=fitted(sprite,footprint)
    key=hashlib.sha256((record["id"]+repr(image.size)).encode()).hexdigest()[:12]
    filename="hd_"+record["id"]+"_"+key+".png"
    path=out/filename
    if not path.exists():image.save(path,optimize=True)
    return {"path":"res://"+path.as_posix(),"image_size":list(image.size),
            "crop_origin":[round(anchor[0]+offset[0],3),round(anchor[1]+offset[1],3)],
            "hd_asset":record["id"],"hd_source_sha256":record["sha256"]}

def original_digest(m):
    clean=copy.deepcopy(m)
    clean["objects"]=[{k:v for k,v in o.items() if not k.startswith("hd_")} for o in m["objects"] if not o.get("hd_added")]
    return geometry_digest(clean)

def apply_room(room,records,sprites):
    out=directory(room);path=out/(room+".json")
    m=json.loads(path.read_text())
    assert m["model_revision"]=="environment_mesh_v1" and not m.get("hd_revision")
    baseline=geometry_digest(m)
    assert baseline==m["model_report"]["geometry_sha256"]
    before_count=len(m["objects"])
    base_reachable=len(reachable(m["objects"],m["spawn"]))
    floor=Image.new("RGBA",(W,H))
    for chunk in m["chunks"]:
        x,y,w,h=chunk["rect"]
        with Image.open(resource(chunk["path"])) as im:floor.paste(im.convert("RGBA"),(x,y))
    before=composite(floor,m)
    used=set();replaced=0;added=0
    for obj in m["objects"]:
        name=next((name for prefix,name in MAPPING[room].items() if obj["name"].startswith(prefix)),None)
        if name is None:continue
        # Every second repeated fixture keeps its previous detailed model;
        # preserve visual variety, and replace all unique objectives.
        if replaced%3==2 and room+"_"+name in used:
            replaced+=1
            continue
        key=room+"_"+name
        a,b,c,d=rect(obj)
        obj.update(write_sprite(out,key,sprites[key],records[key],(c-a,d-b),obj["anchor"]))
        used.add(key);replaced+=1
    for name in NAMES[room]:
        key=room+"_"+name
        if key in used:continue
        rec=records[key]
        w=round(rec["footprint"][0]*PPM);d=round(rec["footprint"][1]*PPM*COS)
        placed=False
        for x,y in candidates(m,room,name):
            if not free_at(x,y,w,d,m):continue
            obj={"id":"hd_"+key,"name":"HD "+name.replace("_"," "),"kind":"movable" if name in MOVABLE else "static",
                 "anchor":[x,y],"polygon":[[x-w/2,y-d/2],[x+w/2,y-d/2],[x+w/2,y+d/2],[x-w/2,y+d/2]],"hd_added":True}
            if obj["kind"]=="movable":obj["mass"]=18.0
            m["objects"].append(obj)
            if not nav_ok(m,base_reachable):
                m["objects"].pop();continue
            obj.update(write_sprite(out,key,sprites[key],rec,(w,d),obj["anchor"]))
            used.add(key);added+=1;placed=True;break
        assert placed,(room,name,"No safe placement")
    assert used=={room+"_"+name for name in NAMES[room]}
    assert original_digest(m)==baseline,"Existing physical geometry changed"
    assert nav_ok(m,base_reachable),"Navigation regressed"
    assert len(m["objects"])==before_count+added
    after=composite(floor,m)
    delta=changed_fraction(before,after,12)
    assert delta>.001,(room,delta)
    m["hd_revision"]=REVISION
    m["hd_report"]={"assets":sorted(used),"replaced":sum("hd_asset" in o and not o.get("hd_added") for o in m["objects"]),
                    "added":added,"original_geometry_sha256":baseline,"changed_fraction":delta}
    path.write_text(json.dumps(m,indent=2))
    for o in m["objects"]:
        if "hd_asset" not in o:continue
        assert o["hd_source_sha256"]==records[o["hd_asset"]]["sha256"]
        with Image.open(resource(o["path"])) as im:assert im.size==tuple(o["image_size"]) and im.mode=="RGBA"
    # Reuse the same published production framebuffer reference, with true new art.
    preview=after.copy();preview.thumbnail((1800,1170),Image.Resampling.LANCZOS)
    preview.convert("RGB").save(f"build/{room}-hd-preview.png")
    boxes=[(x-640,y-360,x+640,y+360) for x in range(640,W-639,480) for y in range(360,H-359,360)]
    box=max(boxes,key=lambda b:changed_fraction(before.crop(b),after.crop(b),12))
    panel=Image.new("RGB",(2560,720))
    panel.paste(before.crop(box).convert("RGB"),(0,0));panel.paste(after.crop(box).convert("RGB"),(1280,0))
    panel.save(f"build/{room}-hd-comparison.png")
    if room=="reception":
        after.convert("RGB").save("build/reception-large-composite.png")
        preview.save("build/reception-large-preview.png")
        x,y=m["spawn"];x=min(W-640,max(640,x));y=min(H-360,max(360,y))
        with Image.open("build/reception-opening-comparison.png") as old:prior=old.convert("RGB")
        prior.paste(after.crop((x-640,y-360,x+640,y+360)).convert("RGB"),(1280,0))
        prior.save("build/reception-opening-comparison.png")
    else:preview.save("build/"+room+("-large-preview.png" if room=="ward" else "-macro-preview.png"))
    print("PASS HD art placement",room,m["hd_report"],flush=True)
    return m["hd_report"]

def main():
    records=validate_pack()
    sprites={}
    with zipfile.ZipFile(PACK) as z:
        for key,rec in records.items():
            with Image.open(io.BytesIO(z.read(rec["file"]))) as source:
                assert source.mode=="RGBA" and list(source.size)==rec["size"]
                assert source.getchannel("A").getextrema()==(0,255)
                sprites[key]=source.copy()
    report={room:apply_room(room,records,sprites) for room in ROOMS}
    assert sum(len(r["assets"]) for r in report.values())==56
    Path("build/hd-prop-report.json").write_text(json.dumps(report,indent=2))
    print("PASS all 56 exact HD source assets placed in seven sectors")

if __name__=="__main__":main()
