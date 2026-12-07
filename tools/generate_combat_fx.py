"""Original deterministic combat sprites, generated at build time."""
from pathlib import Path
import hashlib,json
import numpy as np
from PIL import Image,ImageDraw
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
N=128
KINDS=("smoke","blood","metal","wood","concrete","casing")
def texture(kind):
    rng=np.random.default_rng(4700+KINDS.index(kind))
    yy,xx=np.mgrid[-1:1:complex(N),-1:1:complex(N)]
    r=np.hypot(xx,yy)
    noise=np.asarray(Image.fromarray(rng.integers(0,255,(12,12),dtype=np.uint8)).resize((N,N),Image.Resampling.BICUBIC),dtype=np.float32)/255
    if kind=="smoke":
        a=np.zeros((N,N))
        for _ in range(11):
            cx,cy=rng.uniform(-.35,.35,2)
            size=rng.uniform(.16,.36)
            a+=np.exp(-((xx-cx)**2+(yy-cy)**2)/(2*size**2))*rng.uniform(.08,.23)
        a=np.clip(a,0,.85)*np.clip((1-r)/.34,0,1)*(.55+.45*noise)
        c=175+noise*65
        rgb=np.stack([c,c,c*.97],axis=2)
    elif kind=="blood":
        theta=np.arctan2(yy,xx)
        border=.49+.10*np.sin(theta*5+.9)+.08*np.cos(theta*9)
        a=np.clip((border-r)*16,0,1)*(.73+.27*noise)
        for _ in range(17):
            cx,cy=rng.uniform(-.83,.83,2)
            if np.hypot(cx,cy)>.88: continue
            radius=rng.uniform(.018,.08)
            a=np.maximum(a,np.clip((radius-np.hypot(xx-cx,yy-cy))*25,0,.9))
        c=45+noise*42
        rgb=np.stack([c,c*.17,c*.12],axis=2)
    elif kind=="casing":
        img=Image.new("RGBA",(N,N))
        d=ImageDraw.Draw(img)
        d.rounded_rectangle((19,46,109,82),radius=7,fill=(114,88,43,255))
        d.rectangle((26,49,100,58),fill=(204,165,85,255))
        d.rectangle((26,59,100,72),fill=(160,119,51,255))
        d.rectangle((20,46,27,82),fill=(92,70,36,255))
        d.rectangle((99,47,107,81),fill=(225,185,100,255))
        return img
    else:
        a=np.clip((.61-r)*10,0,1)*(.36+.42*noise)
        a=np.maximum(a,np.clip((.21-r)*22,0,1))
        color={"metal":(100,112,113),"wood":(112,86,55),"concrete":(101,106,97)}[kind]
        rgb=np.asarray(color)[None,None,:]*(.36+noise[...,None]*.64)
        for j in range(7):
            ang=j*2.399+rng.uniform(-.3,.3)
            along=xx*np.cos(ang)+yy*np.sin(ang)
            across=np.abs(-xx*np.sin(ang)+yy*np.cos(ang))
            crack=(along>.13)&(along<rng.uniform(.38,.77))&(across<(.012 if kind=="concrete" else .025))
            a=np.maximum(a,crack*.75)
            rgb[crack]*=.55
    return Image.fromarray(np.dstack([np.clip(rgb,0,255),np.clip(a*255,0,255)]).astype(np.uint8),"RGBA")
def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    for kind in KINDS:
        img=texture(kind)
        assert img.size==(128,128)
        alpha=img.getchannel("A")
        assert alpha.getextrema()[0]==0 and alpha.getextrema()[1]>90
        assert not any(alpha.getpixel(p) for p in [(0,0),(127,0),(0,127),(127,127)])
        path=OUT/f"combat_fx_{kind}.png"
        img.save(path,optimize=True)
        report[path.name]={"source":"Original COLAPSO procedural raster","license":"Original project art","author":"COLAPSO","transformation":"seeded texture and soft alpha mask","width":128,"height":128,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()}
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.47 six original combat effect textures",flush=True)
if __name__=="__main__": main()
