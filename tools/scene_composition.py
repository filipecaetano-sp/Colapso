"""Authored production composition: no global furniture scattering.
The source pack stays immutable. Every accepted physical rectangle and visible
sprite rectangle is checked before placement. Walls are a single cutaway
surface baked from a non-overlapping rectangle union, not overlapping sprites.
"""
import copy,hashlib,io,json,math,random,struct,wave,zipfile
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageChops,ImageFont
try:
    from .hd_prop_contract import PACK,NAMES,ROOMS,validate_pack
    from .environment_foundry import directory,resource,rect,changed_fraction,W,H
    from .hd_prop_pipeline import reachable
    from .architecture_finish import visual_wall, merge_segments, finish_walls, local_wear, lightmap, grade_sprite
except ImportError:
    from hd_prop_contract import PACK,NAMES,ROOMS,validate_pack
    from environment_foundry import directory,resource,rect,changed_fraction,W,H
    from hd_prop_pipeline import reachable
    from architecture_finish import visual_wall, merge_segments, finish_walls, local_wear, lightmap, grade_sprite

REVISION="authored_atmosphere_v3"
SPEC=Path("art/scene_direction.json")
PPM=1600/15.8
CELL=24
# Six curated bays, separated by a generous central combat spine.
BAYS=[(230,250,1800,960),(3000,250,4570,960),
      (230,1190,1800,1900),(3000,1190,4570,1900),
      (230,2170,1800,2820),(3000,2170,4570,2820)]
# Asset-specific contact pivots, normalized against the trimmed source sprite.
# A tall stand has a ground contact lower than a broad bed or desk.
PIVOT={
"desk":(.50,.78),"bench":(.50,.83),"kiosk":(.50,.90),"brochures":(.50,.90),
"planter":(.50,.91),"luggage_cart":(.50,.88),"waste_bin":(.50,.91),"sign":(.50,.89),
"stretcher":(.50,.79),"screen":(.50,.90),"crash_cart":(.50,.88),"iv_stand":(.50,.94),
"monitor":(.50,.92),"cabinet":(.50,.90),"oxygen_cart":(.50,.91),
"shelves":(.50,.90),"counter":(.50,.79),"drug_cabinet":(.50,.90),"cart":(.50,.87),
"fridge":(.50,.90),"crates":(.50,.84),"sink":(.50,.85),"pallet":(.50,.78),
"locker":(.50,.90),"crate":(.50,.79),"shield_rack":(.50,.89),"surveillance":(.50,.86),
"barricade":(.50,.83),"cage":(.50,.90),"inspection":(.50,.89),
"generator":(.50,.80),"console":(.50,.87),"breaker":(.50,.90),"workbench":(.50,.86),
"spool":(.50,.84),"fuel":(.50,.84),"pump":(.50,.82),
"bed":(.50,.78),"nightstand":(.50,.88),"wheelchair":(.50,.84),"chair":(.50,.84),
"workstation":(.50,.83),"specimen":(.50,.90),"microscope":(.50,.85),
"freezer":(.50,.83),"chemicals":(.50,.90),"autoclave":(.50,.90),"analyzer":(.50,.85)}
MOVABLE={"cart","luggage_cart","crash_cart","wheelchair","nightstand","crate","crates","chair"}
# Candidate positions are local to a named bay and arranged into two rows;
# never search the rest of the map simply to force a prop to appear.
SLOTS=[(.24,.42),(.71,.42),(.24,.80),(.71,.80),(.48,.65)]
def intersects(a,b,gap=0):
    return a[0]<b[2]+gap and a[2]>b[0]-gap and a[1]<b[3]+gap and a[3]>b[1]-gap
def subtract(a,b):
    if not intersects(a,b):return [a]
    x,y,r,t=a;u,v,w,z=b
    l,top,rr,bot=max(x,u),max(y,v),min(r,w),min(t,z)
    return [q for q in ((x,y,r,top),(x,bot,r,t),(x,top,l,bot),(rr,top,r,bot)) if q[2]>q[0] and q[3]>q[1]]
def wall_union(rects):
    out=[]
    for item in rects:
        pending=[item]
        for old in out:
            pending=[piece for p in pending for piece in subtract(p,old)]
        out.extend(pending)
    return out
def split_wall(a,max_length=184):
    x,y,r,t=a
    horizontal=r-x>=t-y
    span=(r-x) if horizontal else (t-y)
    n=max(1,math.ceil(span/max_length))
    if horizontal:return [(round(x+(r-x)*i/n,3),y,round(x+(r-x)*(i+1)/n,3),t) for i in range(n)]
    return [(x,round(y+(t-y)*i/n,3),r,round(y+(t-y)*(i+1)/n,3)) for i in range(n)]
def wall_layout(m,room,spec):
    exit_prop=next(o for o in m["objects"] if o["name"]=="Sealed service door")
    a,b,c,d=rect(exit_prop)
    outer=[(84,134,116,2986),(4684,134,4716,2986),(84,2954,4716,2986),
           (116,134,a,166),(c,134,4684,166)]
    inner=[]
    for axis,fixed,lo,hi,thickness in spec["walls"]:
        half=thickness/2
        inner.append((lo,fixed-half,hi,fixed+half) if axis=="h" else (fixed-half,lo,fixed+half,hi))
    protected=[m["spawn"],[2400,300]]+[p["point"] for p in m["portals"]]
    for px,py in protected:
        inner=[part for a in inner for part in subtract(a,(px-150,py-150,px+150,py+150))]
    # Joining by union removes all duplicate area, including T/L/crossings.
    segments=[p for a in wall_union(outer+inner) for p in split_wall(a)]
    assert all(not intersects(a,b) for i,a in enumerate(segments) for b in segments[i+1:])
    return segments,exit_prop

def make_sprite(source,record,name):
    w,d=record["footprint"]
    size_gain=1.12 if name in ("desk","bench","counter","shelves","bed","stretcher","generator","workstation") else 1.28
    width=round((.90*w+.52*d)*PPM*size_gain)
    width=max(68,min(430,width))
    height=round(source.height*width/source.width)
    # No stretching or upscaling beyond the source resolution.
    if width>source.width:
        width=source.width;height=source.height
    image=source.resize((width,height),Image.Resampling.LANCZOS)
    px,py=PIVOT[name]
    return image,(round(width*px,3),round(height*py,3)),(round(w*PPM*.90*size_gain),round(d*PPM*.84*size_gain))
def sprite_rect(entry):
    x,y=entry["crop_origin"];w,h=entry["image_size"]
    return (x,y,x+w,y+h)
def polygon(a):
    x,y,r,t=a
    return [[x,y],[r,y],[r,t],[x,t]]
def protected_rects(m):
    return [(x-140,y-140,x+140,y+140) for x,y in [m["spawn"],[2400,300]]+[p["point"] for p in m["portals"]]]
def can_place(ground,visual,bay,wall,occupied,protected):
    if ground[0]<bay[0] or ground[1]<bay[1] or ground[2]>bay[2] or ground[3]>bay[3]:return False
    if visual[0]<bay[0]-10 or visual[1]<bay[1]-10 or visual[2]>bay[2]+10 or visual[3]>bay[3]+10:return False
    if any(intersects(visual,visual_wall(w),10) or intersects(ground,w,26) for w in wall):return False
    if any(intersects(ground,p,18) or intersects(visual,p,10) for p in protected):return False
    if any(intersects(ground,g,46) or intersects(visual,v,14) for g,v in occupied):return False
    return True
def layout(m,room,spec,records,sprites):
    walls,exit_prop=wall_layout(m,room,spec)
    out=directory(room)
    invisible="res://"+(out/"cutaway_collision.png").as_posix()
    entries=[]
    for i,a in enumerate(walls):
        x,y,r,t=a;cx=(x+r)/2;cy=(y+t)/2
        entries.append({"id":f"architecture_{i:03}","name":"Architectural wall","kind":"static","anchor":[cx,cy],"polygon":polygon(a),"path":invisible,"image_size":[2,2],"crop_origin":[cx,cy],"architecture":True})
    entries.append(copy.deepcopy(exit_prop))
    occupied=[(rect(exit_prop),sprite_rect(exit_prop))]
    protected=protected_rects(m)
    placed=[];skipped=[]
    assets={}
    for zone,bay in enumerate(spec["bays"]):
        label,*names=spec["zones"][zone]
        assert len(names)<=len(SLOTS)
        for index,name in enumerate(names):
            key=room+"_"+name
            if key not in assets:assets[key]=make_sprite(sprites[key],records[key],name)
            image,(px,py),(w,d)=assets[key]
            fx,fy=SLOTS[index]
            bx,by,br,bb=bay
            center=(bx+(br-bx)*fx,by+(bb-by)*fy)
            # Ordered local corrections only: at most 240 pixels from authored slot.
            offsets=[(dx,dy) for dy in (0,-60,60,-120,120,-180,180,-240,240) for dx in (0,-60,60,-120,120,-180,180,-240,240)]
            offsets.sort(key=lambda q:abs(q[0])+abs(q[1]))
            chosen=None
            for dx,dy in offsets:
                x,y=round(center[0]+dx),round(center[1]+dy)
                ground=(x-w/2,y-d/2,x+w/2,y+d/2)
                visual=(x-px,y-py,x-px+image.width,y-py+image.height)
                if can_place(ground,visual,bay,walls,occupied,protected):
                    chosen=(x,y,ground,visual);break
            # Optional furnishings may be omitted; a focal point or mission console may not.
            mandatory=index==0
            if chosen is None:
                if mandatory:
                    # One deterministic local bay search, no global fallback.
                    for y in range(by+160,bb-60,40):
                        for x in range(bx+100,br-90,40):
                            ground=(x-w/2,y-d/2,x+w/2,y+d/2);visual=(x-px,y-py,x-px+image.width,y-py+image.height)
                            if can_place(ground,visual,bay,walls,occupied,protected):
                                chosen=(x,y,ground,visual);break
                        if chosen:break
                    assert chosen,(room,label,name,"missing focal object")
                else:
                    skipped.append([label,name]);continue
            x,y,ground,visual=chosen
            title="Generator control console" if room=="generators" and name=="console" and zone==0 else ("Evidence terminal" if room=="laboratory" and name=="analyzer" and zone==0 else "HD "+name.replace("_"," "))
            kind="movable" if name in MOVABLE else "static"
            e={"id":f"scene_{zone}_{index}","name":title,"kind":kind,"anchor":[x,y],"polygon":polygon(ground),
               "path":"res://"+(out/("scene_"+key+".png")).as_posix(),"image_size":list(image.size),
               "crop_origin":[round(visual[0],3),round(visual[1],3)],"hd_asset":key,
               "hd_source_sha256":records[key]["sha256"],"zone":label,"ground_pivot":[px,py]}
            if kind=="movable":e["mass"]=18.0
            entries.append(e);occupied.append((ground,visual));placed.append(e)
    return entries,walls,placed,skipped,assets

def validate_layout(m):
    walls=[rect(e) for e in m["objects"] if e.get("architecture")]
    props=[e for e in m["objects"] if "hd_asset" in e]
    assert len(walls)>40
    assert len(props)>=6 and len({p["zone"] for p in props})==6
    assert all(not intersects(a,b) for i,a in enumerate(walls) for b in walls[i+1:])
    for i,p in enumerate(props):
        assert all(not intersects(sprite_rect(p),visual_wall(w)) and not intersects(rect(p),w) for w in walls)
        assert all(not intersects(sprite_rect(p),sprite_rect(q)) and not intersects(rect(p),rect(q)) for q in props[i+1:])
        assert all(not intersects(rect(p),q) for q in protected_rects(m))
        assert not (1800<p["anchor"][0]<3000)
    seen=reachable(m["objects"],m["spawn"])
    assert len(seen)>W//CELL*(H//CELL)*.65,(m["room_id"],len(seen))
    for pos in [m["spawn"],[2400,300]]+[p["point"] for p in m["portals"]]:
        assert tuple(int(v//CELL) for v in pos) in seen,(m["room_id"],pos)
    assert len(m["objects"])>=70
    return len(seen)

def floor_art(room,m,spec,walls,props):
    rng=random.Random(int(hashlib.sha256(room.encode()).hexdigest()[:8],16))
    color=tuple(spec["color"])
    im=Image.new("RGB",(W,H),(22,26,27));draw=ImageDraw.Draw(im)
    draw.rectangle((100,150,4700,2970),fill=color)
    for i,(a,b,c,d) in enumerate(spec["bays"]):
        tint=tuple(max(0,min(255,v+((-1)**i)*7)) for v in color)
        draw.rectangle((a-70,b-55,c+70,d+55),fill=tint)
        step=96 if room in ("reception","triage","ward","laboratory") else 144
        for y in range(b-55,d+55,step):
            for x in range(a-70,c+70,step):
                t=rng.randint(-5,5);shade=tuple(max(0,min(255,v+t)) for v in tint)
                draw.rectangle((x,y,min(c+70,x+step),min(d+55,y+step)),fill=shade,outline=tuple(max(0,v-18) for v in shade),width=2)
        draw.rectangle((a-70,b-55,c+70,d+55),outline=tuple(max(0,v-25) for v in color),width=3)
    # Walkway is deliberately uncluttered; worn floor markings and thresholds.
    for x in (2050,2750):
        for y in range(230,2820,120):
            draw.rectangle((x,y,x+5,y+74),fill=(133,116,66))
    for _ in range(2500):
        x,y=rng.randrange(130,4670),rng.randrange(180,2940)
        draw.line((x,y,x+rng.randint(3,24),y+rng.randint(-4,4)),fill=tuple(max(0,v-rng.randint(9,24)) for v in color),width=1)
    noise=Image.effect_noise((W,H),9).convert("RGB")
    im=Image.blend(im,ImageChops.add(im,noise,offset=-128),.45)
    # Contact shadows follow the NEW furniture and wall layout, never ghost shadows.
    shadow=Image.new("L",(W,H));sd=ImageDraw.Draw(shadow)
    for a in walls:sd.rectangle((a[0]-8,a[1]-8,a[2]+8,a[3]+14),fill=125)
    for p in props:
        if p["kind"]!="static":continue # movable shadows belong to runtime
        x,y,r,t=rect(p)
        sd.ellipse((x-10,y-10,r+10,t+14),fill=115)
    im=Image.composite(ImageChops.multiply(im,Image.new("RGB",im.size,(85,89,88))),im,shadow.filter(ImageFilter.GaussianBlur(13)))
    im,wet=local_wear(im,room,props,spec["bays"])
    structural_details,occluder_count=finish_walls(im,walls,room,color,noise,spec["material"])
    draw=ImageDraw.Draw(im)
    # Entrances are unambiguous and never hidden by props.
    for portal in m["portals"]:
        x,y=map(int,portal["point"])
        if portal["kind"]=="sewer":
            draw.ellipse((x-48,y-38,x+48,y+38),fill=(45,53,53),outline=(144,150,139),width=4)
            draw.ellipse((x-35,y-27,x+35,y+27),fill=(8,14,15),outline=(82,90,85),width=3)
        else:
            draw.rounded_rectangle((x-52,y-37,x+52,y+37),radius=5,fill=(56,64,64),outline=(146,152,138),width=4)
            draw.rectangle((x-40,y-25,x+40,y+25),fill=(10,15,16))
            for dy in (-25,25):draw.line((x-40,y+dy,x+40,y+dy),fill=(118,126,119),width=3)
    centers=[]
    for i,(a,b,c,d) in enumerate(spec["bays"]):
        x=(a+c)//2;y=(b+d)//2;centers.append([x,y])
    light=lightmap((W,H),centers,walls,m["spawn"])
    ambient=spec["ambient"]
    dark=ImageChops.multiply(im,Image.new("RGB",im.size,(round(ambient*255),)*3))
    lit=ImageChops.multiply(im,Image.new("RGB",im.size,tuple(min(255,int(v*.70+78)) for v in spec["light"])))
    return Image.composite(lit,dark,light).convert("RGBA"),light,centers,wet,structural_details,occluder_count

def audio_loop(path,kind,room):
    rate=16000;seconds=8;n=rate*seconds
    rng=random.Random(510+ROOMS.index(room));data=bytearray();last=0.
    for i in range(n):
        t=i/rate;last=last*.985+rng.uniform(-1,1)*.015
        if kind=="generator":v=.23*math.sin(math.tau*48*t)+.09*math.sin(math.tau*96*t)+last*.8
        elif kind=="electrical":v=.14*math.sin(math.tau*60*t)+.055*math.sin(math.tau*120*t)+last*.35
        elif kind=="refrigeration":v=.08*math.sin(math.tau*54*t)+.06*math.sin(math.tau*108*t)+last*.65
        else:v=.045*math.sin(math.tau*42*t)+last*1.1
        # Eight-second seamless periodic tone; fade noise at loop boundaries.
        env=min(1,i/640,(n-1-i)/640);data.extend(struct.pack("<h",round(max(-1,min(1,v*env))*22000)))
    with wave.open(str(path),"wb") as f:
        f.setnchannels(1);f.setsampwidth(2);f.setframerate(rate);f.writeframes(data)

def composite_scene(floor,m):
    im=floor.copy()
    for e in sorted(m["objects"],key=lambda e:e["anchor"][1]):
        if e.get("architecture"):continue
        with Image.open(resource(e["path"])) as sp:im.alpha_composite(sp.convert("RGBA"),tuple(round(x) for x in e["crop_origin"]))
    return im

def apply(room,spec,records,sprites):
    out=directory(room);mp=out/(room+".json")
    m=json.loads(mp.read_text())
    before=Image.new("RGBA",(W,H))
    for ch in m["chunks"]:
        x,y,w,h=ch["rect"]
        with Image.open(resource(ch["path"])) as im:before.paste(im.convert("RGBA"),(x,y))
    before=composite_scene(before,m)
    entries,walls,placed,skipped,assets=layout(m,room,spec,records,sprites)
    m["objects"]=entries
    reach=validate_layout(m)
    floor,light,centers,wet,structural_details,occluder_count=floor_art(room,m,spec,walls,placed)
    Image.new("RGBA",(2,2),(0,0,0,0)).save(out/"cutaway_collision.png")
    # Reuse textures by asset and quantized local light tier. Mobile-friendly.
    graded=set()
    for entry in placed:
        key=entry["hd_asset"];image,pivot,footprint=assets[key]
        x,y=map(round,entry["anchor"])
        sprite,level=grade_sprite(image,spec["ambient"],light.getpixel((x,y)))
        filename=f"scene_{key}_l{level}.png"
        if filename not in graded:
            sprite.save(out/filename,optimize=True)
            graded.add(filename)
        entry["path"]="res://"+(out/filename).as_posix()
    for ch in m["chunks"]:
        x,y,w,h=ch["rect"]
        floor.crop((x,y,x+w,y+h)).convert("RGB").save(resource(ch["path"]),compress_level=5)
    # Generated base furniture and intermediate copies are no longer referenced
    # by this production sector. Keep legacy fixture assets elsewhere intact.
    used_paths={e["path"] for e in entries}
    for pattern in ("env_*.png","mesh_*.png","hd_*.png","scene_*.png"):
        for p in out.glob(pattern):
            if "res://"+p.as_posix() not in used_paths:p.unlink()
    audio=out/"scene_ambience.wav";audio_loop(audio,spec["sound"],room)
    m["scene_revision"]=REVISION
    m["atmosphere"]={"ambient":spec["ambient"],"effect":spec["effect"],"color":spec["light"],
                     "hotspots":centers,"audio":"res://"+audio.as_posix(),
                     "occluders":[list(w) for w in merge_segments(walls)],"wetspots":wet}
    # Historical reports describe the superseded cached art, never current geometry.
    for key in ("environment_report","model_report","hd_report","hd_revision","model_revision","environment_revision"):
        m.pop(key,None)
    report={"walls":len(walls),"placed":len(placed),"zones":6,"assets":sorted({p["hd_asset"] for p in placed}),
            "omitted_optional":skipped,"reachable_cells":reach,"wall_overlap":0,"prop_visual_overlap":0,
            "ambient":spec["ambient"],"structural_details":structural_details,
            "occluders":occluder_count,"wetspots":len(wet),"graded_textures":len(graded),
            "wall_projection_px":24,"layout":spec["layout"],"wall_material":spec["material"],
            "wall_geometry_sha256":hashlib.sha256(json.dumps(walls,sort_keys=True).encode()).hexdigest(),
            "sprite_size_min":min(e["image_size"][0] for e in placed)}
    m["scene_report"]=report
    mp.write_text(json.dumps(m,indent=2))
    after=composite_scene(floor,m)
    report["changed_fraction"]=changed_fraction(before,after,12)
    assert report["changed_fraction"]>.08,(room,report)
    mp.write_text(json.dumps(m,indent=2))
    preview=after.copy();preview.thumbnail((1800,1170),Image.Resampling.LANCZOS)
    preview.convert("RGB").save(f"build/{room}-scene-preview.png")
    x,y=m["spawn"];x=min(W-640,max(640,x));y=min(H-360,max(360,y));box=(x-640,y-360,x+640,y+360)
    panel=Image.new("RGB",(2560,720))
    panel.paste(before.crop(box).convert("RGB"),(0,0));panel.paste(after.crop(box).convert("RGB"),(1280,0))
    panel.save(f"build/{room}-scene-comparison.png")
    if room=="reception":
        after.convert("RGB").save("build/reception-large-composite.png")
        preview.save("build/reception-large-preview.png")
        with Image.open("build/reception-opening-comparison.png") as old:previous=old.convert("RGB")
        previous.paste(after.crop(box).convert("RGB"),(1280,0))
        previous.save("build/reception-opening-comparison.png")
    else:preview.save("build/"+room+("-large-preview.png" if room=="ward" else "-macro-preview.png"))
    assert structural_details>0 and 0<occluder_count<=len(walls)
    print("PASS authored scene",room,report,flush=True)
    return report

def main():
    specs=json.loads(SPEC.read_text());assert specs["revision"]==REVISION and set(specs["rooms"])==set(ROOMS)
    records=validate_pack()
    sprites={}
    with zipfile.ZipFile(PACK) as z:
        for key,rec in records.items():
            with Image.open(io.BytesIO(z.read(rec["file"]))) as im:
                assert im.mode=="RGBA" and list(im.size)==rec["size"]
                sprites[key]=im.copy()
    reports={room:apply(room,specs["rooms"][room],records,sprites) for room in ROOMS}
    assert len({v["wall_geometry_sha256"] for v in reports.values()})==len(ROOMS)
    assert len({v["wall_material"] for v in reports.values()})==len(ROOMS)
    Path("build/scene-direction-report.json").write_text(json.dumps(reports,indent=2))
    print("PASS seven authored environments, six zones each, wall union, protected routes and local ambiance")

if __name__=="__main__":main()
