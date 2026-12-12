"""Production cutaway wall finish, wall-occluded baked lighting and local surface wear.
All architectural features are masks or floor decals; no new colliders, nodes or
global decoration search. Coordinates are the native production pixel grid.
"""
import math, random, hashlib
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageFont

RISE=24
SCALE=8

def visual_wall(a):
    x,y,r,t=a
    return (x,y-RISE,r,t)

def merge_segments(rects):
    """Coalesce contiguous collinear rectangles without changing their union."""
    out=[tuple(a) for a in rects]
    changed=True
    while changed:
        changed=False
        for i,a in enumerate(out):
            for j in range(i+1,len(out)):
                b=out[j]
                q=None
                if a[1]==b[1] and a[3]==b[3] and (abs(a[2]-b[0])<.001 or abs(b[2]-a[0])<.001):
                    q=(min(a[0],b[0]),a[1],max(a[2],b[2]),a[3])
                elif a[0]==b[0] and a[2]==b[2] and (abs(a[3]-b[1])<.001 or abs(b[3]-a[1])<.001):
                    q=(a[0],min(a[1],b[1]),a[2],max(a[3],b[3]))
                if q:
                    out[i]=q;out.pop(j);changed=True;break
            if changed:break
    return out

def union_mask(size,walls):
    mask=Image.new("L",size);d=ImageDraw.Draw(mask)
    for x,y,r,t in walls:
        d.rectangle((math.floor(x),math.floor(y),math.ceil(r)-1,math.ceil(t)-1),fill=255)
    return mask

def shifted(mask,dy):
    out=Image.new("L",mask.size);out.paste(mask,(0,dy));return out

def tone(color,f):
    return tuple(max(0,min(255,round(v*f))) for v in color)

def texture(size,color,noise,strength=.65):
    base=Image.new("RGB",size,color)
    return Image.blend(base,ImageChops.add(base,noise,offset=-128),strength)

def finish_walls(im,walls,room,color,noise,material="plaster"):
    size=im.size
    base=union_mask(size,walls)
    cap=shifted(base,-RISE)
    volume=base.copy()
    for dy in range(-RISE,0,3):
        volume=ImageChops.lighter(volume,shifted(base,dy))
    volume=ImageChops.lighter(volume,cap)
    face=ImageChops.subtract(volume,cap)
    finishes={"plaster":(166,158,143),"ceramic":(154,187,179),"painted_brick":(146,130,102),"reinforced":(101,114,106),"corrugated":(129,124,102),"hospital_tile":(165,184,187),"sealed_panels":(118,149,162)}
    wall_color=finishes[material]
    # Layer masks derived from a single union: no overlapping wall sprites or
    # double outlines at T-junctions and corners.
    face_art=texture(size,tone(wall_color,.57),noise,.78)
    face_shadow=ImageChops.subtract(face,face.filter(ImageFilter.MinFilter(5)))
    face_art=Image.composite(Image.new("RGB",size,tone(wall_color,.38)),face_art,face_shadow)
    im.paste(face_art,(0,0),face)
    cap_art=texture(size,wall_color,noise,.9)
    inset=cap.filter(ImageFilter.MinFilter(7))
    lip=ImageChops.subtract(cap,inset)
    cap_art=Image.composite(Image.new("RGB",size,tone(wall_color,.70)),cap_art,lip)
    rng=random.Random(int(hashlib.sha256(("structure/"+room).encode()).hexdigest()[:8],16))
    # Details are clipped to the unified cap, including cracks and worn edges.
    marks=cap_art.copy();d=ImageDraw.Draw(marks)
    count=0
    merged=merge_segments(walls)
    utility=room in ("generators","security","laboratory")
    for x,y,r,t in merged:
        x,y,r,t=map(round,(x,y,r,t))
        if r-x>=t-y:
            for q in range(x+45,r-20,112):
                d.line((q,y-RISE+3,q+4,t-RISE-4),fill=tone(wall_color,.64),width=2)
                if utility:
                    d.rectangle((q-5,y-RISE+6,q+5,y-RISE+12),fill=(86,88,78))
            if utility and r-x>100:
                py=(y+t)//2-RISE
                d.line((x+8,py,r-8,py),fill=(50,57,57),width=7)
                d.line((x+8,py-2,r-8,py-2),fill=(146,143,122),width=2)
                for q in range(x+36,r-15,76):
                    d.rectangle((q-3,py-5,q+3,py+5),fill=(90,93,87))
        else:
            for q in range(y+40,t-20,112):
                d.line((x+4,q-RISE,r-4,q-RISE+3),fill=tone(wall_color,.64),width=2)
            if utility and t-y>100:
                px=(x+r)//2
                d.line((px,y-RISE+8,px,t-RISE-8),fill=(50,57,57),width=7)
                d.line((px-2,y-RISE+8,px-2,t-RISE-8),fill=(146,143,122),width=2)
        if max(r-x,t-y)>110:
            count+=1
            for k in range(3):
                px=rng.randint(x+3,max(x+3,r-4));py=rng.randint(y-RISE+3,max(y-RISE+3,t-RISE-4))
                pts=[(px,py),(px+4,py+3),(px+2,py+8),(px+9,py+11)]
                d.line(pts,fill=tone(wall_color,.55),width=1)
                d.polygon([(px,py),(px+4,py-2),(px+7,py+2),(px+1,py+4)],fill=tone(wall_color,.78))
    # Material-specific pattern, clipped to the unified wall cap.
    patterns={"plaster":(180,2),"ceramic":(42,2),"painted_brick":(29,2),"reinforced":(92,3),"corrugated":(12,2),"hospital_tile":(34,2),"sealed_panels":(128,3)}
    pitch,stroke=patterns[material]
    for x,y,r,t in merged:
        x,y,r,t=map(round,(x,y,r,t))
        if r-x>=t-y:
            for q in range(x+pitch,r-3,pitch):
                d.line((q,y-RISE+3,q,t-RISE-3),fill=tone(wall_color,.67),width=stroke)
            if material in ("ceramic","hospital_tile","painted_brick"):
                d.line((x+3,(y+t)//2-RISE,r-3,(y+t)//2-RISE),fill=tone(wall_color,.80),width=2)
        else:
            for q in range(y+pitch,t-3,pitch):
                d.line((x+3,q-RISE,r-3,q-RISE),fill=tone(wall_color,.67),width=stroke)
    im.paste(marks,(0,0),cap)
    return count,len(merged)

def local_wear(im,room,props,bays):
    """Small scene-associated patches only; don't scatter furniture or cover lanes."""
    rng=random.Random(int(hashlib.sha256(("wear/"+room).encode()).hexdigest()[:8],16))
    layer=Image.new("RGBA",im.size);d=ImageDraw.Draw(layer)
    wet=[]
    for index,p in enumerate(props):
        if p["kind"]!="static" or index%3!=0:continue
        x,y=map(round,p["anchor"])
        # Wear close to the source prop; no debris colliders in passageways.
        px,py=x+42,y+36
        for k in range(6):
            dx,dy=rng.randint(-34,34),rng.randint(-20,20)
            rx,ry=rng.randint(8,22),rng.randint(3,10)
            color=(26,31,27,42) if room in ("generators","security") else (60,47,37,35)
            d.ellipse((px+dx-rx,py+dy-ry,px+dx+rx,py+dy+ry),fill=color)
        if room in ("generators","ward","triage","laboratory") and index%6==0:
            d.ellipse((px-48,py-18,px+48,py+18),fill=(25,39,40,95))
            d.arc((px-42,py-15,px+42,py+15),195,340,fill=(151,181,179,72),width=2)
            wet.append([px,py])
        for k in range(3):
            sx=px+rng.randint(-22,22);sy=py+rng.randint(-12,12)
            d.line((sx,sy,sx+19,sy+2),fill=(25,31,29,65),width=1)
    im=Image.alpha_composite(im.convert("RGBA"),layer.filter(ImageFilter.GaussianBlur(.65))).convert("RGB")
    return im,wet

def occluded_pool(size,center,radius,strength,walls):
    """Low resolution soft light, with opaque wall shadow hulls.
    A convex rectangle's projected hull covers all rays passing through it.
    The final soft edge is one low-resolution pixel; no cross-room blur.
    """
    w,h=size;cx,cy=center
    low=(math.ceil(w/SCALE),math.ceil(h/SCALE))
    light=Image.new("L",low)
    rx,ry=radius
    x0=max(0,math.floor((cx-rx)/SCALE));x1=min(low[0],math.ceil((cx+rx)/SCALE))
    y0=max(0,math.floor((cy-ry)/SCALE));y1=min(low[1],math.ceil((cy+ry)/SCALE))
    pix=light.load()
    for y in range(y0,y1):
        for x in range(x0,x1):
            rr=((x*SCALE+SCALE*.5-cx)/rx)**2+((y*SCALE+SCALE*.5-cy)/ry)**2
            if rr<1:pix[x,y]=round(strength*(1-math.sqrt(rr))**.75)
    shadow=Image.new("L",low);d=ImageDraw.Draw(shadow)
    for a,b,c,e in walls:
        if c<cx-rx or a>cx+rx or e<cy-ry or b>cy+ry:continue
        if a<=cx<=c and b<=cy<=e:
            # A malformed light placement is rejected by caller's placement tests.
            continue
        corners=[(a,b),(c,b),(c,e),(a,e)]
        far=[]
        for x,y in corners:
            dx,dy=x-cx,y-cy
            scale=max(2,math.hypot(rx,ry)*2/max(1,math.hypot(dx,dy)))
            far.append((cx+dx*scale,cy+dy*scale))
        # Union the swept quadrilaterals, rather than ordering angular points.
        for i in range(4):
            j=(i+1)%4
            d.polygon([(round(x/SCALE),round(y/SCALE)) for x,y in (corners[i],corners[j],far[j],far[i])],fill=255)
        d.polygon([(round(x/SCALE),round(y/SCALE)) for x,y in corners],fill=255)
    return ImageChops.multiply(light,ImageChops.invert(shadow)).filter(ImageFilter.GaussianBlur(.65))

def lightmap(size,centers,walls,spawn):
    merged=merge_segments(walls)
    combined=Image.new("L",(math.ceil(size[0]/SCALE),math.ceil(size[1]/SCALE)))
    for i,center in enumerate(centers):
        combined=ImageChops.lighter(combined,occluded_pool(size,center,(660,445),215 if i%2==0 else 166,merged))
    for center in (spawn,[2400,300]):
        combined=ImageChops.lighter(combined,occluded_pool(size,center,(510,340),195,merged))
    return combined.resize(size,Image.Resampling.BILINEAR)

def grade_sprite(image,ambient,illumination):
    # Four shared brightness tiers; maintain enough visibility for combat.
    level=min(3,max(0,round(illumination*3/255)))
    gain=max(.58,ambient+.20)+level*.075
    rgb=ImageChops.multiply(image.convert("RGB"),Image.new("RGB",image.size,tone((255,255,255),gain)))
    rgb=rgb.convert("RGBA");rgb.putalpha(image.getchannel("A"))
    return rgb,level
