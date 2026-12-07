"""Bake original campaign floor compositions from licensed photographic sources.
No proprietary reference APK files are read or distributed by this tool.
One transparent 3600x2640 atlas per world, loaded only for its active chapter.
"""
from pathlib import Path
import hashlib,json,re
import numpy as np
from PIL import Image
from architectural_details import read_plans,decorate_room

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
SCALE=1
SIZE=(3600,2640)
THEMES=[
    ((0.95,0.90,0.80),(1.0,0.92,0.77)),
    ((0.83,0.91,0.96),(0.82,0.94,1.0)),
    ((0.88,0.97,0.95),(0.78,1.0,0.96)),
    ((0.81,0.94,0.91),(0.78,0.95,1.0)),
]
def room_specs(source):
    rows=[]
    for line in source.splitlines():
        if not line.startswith('{"name":') or '"rooms":[' not in line:
            continue
        rooms=re.findall(r'"name":"([^"]+)","rect":Rect2\((\d+),(\d+),(\d+),(\d+)\),"floor":"(industrial|clinical)"',line)
        rows.append([(name,tuple(map(int,(x,y,w,h))),floor) for name,x,y,w,h,floor in rooms])
    if [len(r) for r in rows]!=[13,12,14,13]:
        raise ValueError("Unexpected campaign plan schema or room count")
    return rows

def compose_room(material,stage,rect,index):
    x,y,w,h=rect
    bw,bh=w//SCALE,h//SCALE
    # 1024 native samples per tile: preserve photographic detail in world space.
    tile_size=1024
    tile=np.asarray(material.resize((tile_size,tile_size),Image.Resampling.LANCZOS),dtype=np.float32)/255
    yy,xx=np.mgrid[0:bh,0:bw]
    sample=tile[(yy+y//SCALE)%tile_size,(xx+x//SCALE)%tile_size]
    dx=np.minimum(xx,bw-1-xx)
    dy=np.minimum(yy,bh-1-yy)
    edge=np.minimum(dx,dy)
    # Soft wall contact shadows are integrated into the ground art.
    shade=0.70+0.30*(1-np.exp(-edge/24.0))
    # Asymmetric light pools and subdued corners, distinct per authored room.
    px=bw*(0.27+0.14*(index%4))
    py=bh*(0.31 if index%2==0 else 0.67)
    pool=np.exp(-(((xx-px)/max(25,bw*.37))**2+((yy-py)/max(22,bh*.42))**2)*1.55)
    rng=np.random.default_rng(stage*1000+index+430)
    coarse=Image.fromarray(rng.integers(25,235,(12,12),dtype=np.uint8)).resize((bw,bh),Image.Resampling.BICUBIC)
    grime=np.asarray(coarse,dtype=np.float32)/255
    dirt=(0.82+0.18*grime)*(0.86+0.14*shade)
    ambient,light=map(np.array,THEMES[stage])
    rgb=sample*shade[...,None]*dirt[...,None]*ambient
    rgb+=pool[...,None]*light*(0.07+sample*0.18)
    rgb=np.clip(rgb,0,1)
    return Image.fromarray(np.uint8(np.round(rgb*255)),mode="RGB").convert("RGBA")

def bake(source,materials):
    rows=room_specs(source)
    plans=read_plans(source)
    result=[]
    fixture_counts=[]
    for stage,rooms in enumerate(rows):
        atlas=Image.new("RGBA",SIZE)
        mask=np.zeros((SIZE[1],SIZE[0]),dtype=np.uint8)
        count=0
        for index,(name,rect,floor) in enumerate(rooms):
            x,y,w,h=rect
            if any(v%SCALE for v in rect):
                raise ValueError("Room not aligned to atlas resolution: "+name)
            bx,by,bw,bh=(v//SCALE for v in rect)
            if bx<0 or by<0 or bx+bw>SIZE[0] or by+bh>SIZE[1]:
                raise ValueError("Room outside world: "+name)
            if mask[by:by+bh,bx:bx+bw].any():
                raise ValueError("Overlapping room art: "+name)
            room=compose_room(materials[floor],stage,rect,index)
            count+=decorate_room(room,stage,plans[stage]['rooms'][index],index,materials['roof'])
            atlas.paste(room,(bx,by))
            mask[by:by+bh,bx:bx+bw]=255
        if not np.array_equal(np.asarray(atlas.getchannel("A")),mask):
            raise ValueError("Incorrect room alpha coverage")
        result.append(atlas)
        fixture_counts.append(count)
    if fixture_counts!=[7,8,6,4]:
        raise ValueError(f'Unexpected service fixture count {fixture_counts}')
    print('PASS 0.46 twenty-five modular architectural installations baked into HD atlas',flush=True)
    return result

def main():
    source=(ROOT/"systems/world_plans.gd").read_text(encoding="utf-8")
    materials={name:Image.open(OUT/f"photo_{name}.png").convert("RGB") for name in ("industrial","clinical","roof")}
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    for stage,atlas in enumerate(bake(source,materials)):
        path=OUT/f"room_art_{stage}.png"
        atlas.save(path,optimize=True)
        report[path.name]={
            "source":"COLAPSO authored room plans + Poly Haven CC0 materials",
            "license":"CC0 source materials; original COLAPSO composition",
            "files":[report[f"photo_{kind}.png"]["source"] for kind in materials],
            "transformation":"native-resolution world-aligned photographic floor composition, wall shading, local light, seeded wear and modular wall service installations",
            "width":atlas.width,"height":atlas.height,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()
        }
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    assert SIZE[0]*SIZE[1]*4 <= 37*1024*1024
    print("PASS four original baked campaign room atlases",flush=True)
    print("PASS HD native 3600x2640 room composition within 37 MiB active atlas budget",flush=True)

if __name__=="__main__":
    main()
