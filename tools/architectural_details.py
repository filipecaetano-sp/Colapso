"""Original modular service installations baked into COLAPSO's HD room art.
All measurements are in world pixels. No proprietary game art or geometry.
"""
import json,re
from PIL import Image, ImageDraw
import numpy as np

def read_plans(source):
    text=source.split("const PLANS := ",1)[1].split("\n]\nstatic func plan",1)[0]+"\n]"
    text=re.sub(r"(?:Rect2|Vector2)\(([^)]+)\)",r"[\1]",text)
    plans=json.loads(text)
    if [len(p["rooms"]) for p in plans]!=[13,12,14,13]:
        raise ValueError("Unexpected plan room counts")
    return plans

def intersects(a,b):
    return a[0]<b[0]+b[2] and b[0]<a[0]+a[2] and a[1]<b[1]+b[3] and b[1]<a[1]+a[3]

def grow(r,n):
    x,y,w,h=r
    return x-n,y-n,w+2*n,h+2*n

def wall_runs(room,index):
    x,y,w,h=room["rect"]
    candidates=[]
    for side in ("N","S","W","E"):
        horizontal=side in ("N","S")
        start=x if horizontal else y
        end=start+(w if horizontal else h)
        door=room["doors"].get(side)
        spans=[(start+32,end-32)] if door is None else [(start+32,door-110),(door+110,end-32)]
        for a,b in spans:
            length=b-a
            if length<72:
                continue
            offset={"N":y+25,"S":y+h-43,"W":x+25,"E":x+w-43}[side]
            bounds=(a,offset,length,18) if horizontal else (offset,a,18,length)
            if any(intersects(grow(bounds,6),prop[0]) for prop in room["props"]):
                continue
            candidates.append((side,bounds))
    if not candidates:
        return []
    offset=index%len(candidates)
    return (candidates[offset:]+candidates[:offset])[:3]

def fixture_style(stage,room,index):
    name=room["name"]
    if stage==2 or name in ("Triagem","Enfermaria","Sala cirúrgica","Farmácia"):
        return "medical_rail"
    if stage==1 or name in ("Oficina mecânica","Garagem de manutenção","Peças e ferramentas"):
        return "pipe"
    if stage==3 or name in ("Central de vigilância","Guarita","Banco de dados"):
        return "conduit"
    return "rail"

def render_run(length,style,metal,seed):
    # The piece is rendered in its canonical horizontal orientation.
    # Metallic texture comes from an already licensed photographed surface.
    height=18
    sprite=Image.new("RGBA",(length,height))
    d=ImageDraw.Draw(sprite)
    d.rounded_rectangle((1,6,length-1,17),radius=4,fill=(0,0,0,105))
    colors={
        "pipe":((97,105,102),(163,173,164),8),
        "conduit":((52,74,77),(117,148,151),5),
        "medical_rail":((116,132,130),(190,207,199),7),
        "rail":((91,84,67),(165,151,115),6)
    }
    dark,light,diameter=colors[style]
    source=np.asarray(metal.convert("L").resize((512,512),Image.Resampling.LANCZOS),dtype=np.float32)/255
    yy,xx=np.mgrid[0:diameter,0:length-4]
    curve=np.sin(np.pi*(yy+0.5)/diameter)**0.65
    noise=source[(yy+seed*17)%512,(xx+seed*53)%512]
    rgb=np.asarray(dark)+curve[...,None]*(np.asarray(light)-np.asarray(dark))
    rgb=rgb*(0.82+noise[...,None]*0.32)
    cylinder=Image.fromarray(np.uint8(np.clip(rgb,0,255)),"RGB").convert("RGBA")
    top=3+(8-diameter)//2
    sprite.alpha_composite(cylinder,(2,top))
    d=ImageDraw.Draw(sprite)
    # Brackets, joint collars, bolt heads and end caps.
    for x in sorted(set([3,length-7]+list(range(38,length-18,55)))):
        d.rectangle((x,1,x+5,14),fill=(56,61,59,255))
        d.rectangle((x+1,2,x+3,12),fill=(137,143,135,255))
        d.point((x+2,3),fill=(218,218,202,255))
        d.point((x+2,11),fill=(27,32,31,255))
    if style=="pipe" and length>=125:
        x=length//2
        d.ellipse((x-6,0,x+6,12),fill=(75,47,37,255),outline=(163,94,66,255),width=2)
        d.line((x-3,6,x+3,6),fill=(207,149,106,255),width=2)
    elif style=="medical_rail":
        for x in range(20,length-13,38):
            d.rounded_rectangle((x,2,x+10,12),radius=2,fill=(155,166,157,255))
            d.ellipse((x+3,5,x+7,9),fill=(50,99,93,255))
    elif style=="conduit":
        for x in range(24,length-14,66):
            d.rectangle((x,2,x+12,13),fill=(51,67,68,255),outline=(121,143,139,255))
            d.rectangle((x+3,5,x+9,8),fill=(139,102,48,255))
    return sprite

def decorate_room(image,stage,room,index,metal):
    rx,ry,_,_=room["rect"]
    runs=wall_runs(room,index)
    for n,(side,(x,y,w,h)) in enumerate(runs):
        style=fixture_style(stage,room,index)
        piece=render_run(max(w,h),style,metal,stage*100+index*3+n)
        if side in ("W","E"):
            piece=piece.transpose(Image.Transpose.ROTATE_90)
        if piece.size!=(w,h):
            raise ValueError("Fixture dimensions do not match footprint")
        image.alpha_composite(piece,(x-rx,y-ry))
    return len(runs)
