"""Deterministic original raster surfaces for COLAPSO, no external assets.
Periodic value noise and material-specific wear; Python standard library only.
"""
import hashlib
import json
import math
import random
import struct
import zlib
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets/art/generated"
N = 512

def noise(seed, cells, size):
    rng = random.Random(seed)
    grid = [[rng.uniform(-1, 1) for _ in range(cells)] for _ in range(cells)]
    coords = []
    for p in range(size):
        u = p * cells / size
        i = int(u)
        t = u-i
        coords.append((i, (i+1)%cells, t*t*(3-2*t)))
    result = []
    for a,b,t in coords:
        for c,d,s in coords:
            lo = grid[a][c]*(1-s)+grid[a][d]*s
            hi = grid[b][c]*(1-s)+grid[b][d]*s
            result.append(lo*(1-t)+hi*t)
    return result

def png(width, height, pixels, rgba=False):
    channels = 4 if rgba else 3
    assert len(pixels) == width*height*channels
    def chunk(name, data):
        return struct.pack(">I",len(data))+name+data+struct.pack(">I",zlib.crc32(name+data)&0xffffffff)
    raw = b"".join(b"\x00"+pixels[i:i+width*channels] for i in range(0,len(pixels),width*channels))
    return b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",width,height,8,6 if rgba else 2,0,0,0))+chunk(b"IDAT",zlib.compress(raw,9))+chunk(b"IEND",b"")

def byte(value):
    return max(0,min(255,round(value)))

def surface(kind, seed):
    rng = random.Random(seed+600)
    a,b,c = [noise(seed+i*17,k,N) for i,k in enumerate((4,16,64))]
    palette = {"industrial":(113,119,115),"clinical":(152,164,158),"wall":(126,130,122),"roof":(90,96,94),"grass":(79,91,64),"road":(85,89,87)}
    base=palette[kind]
    out=bytearray()
    for y in range(N):
        for x in range(N):
            i=y*N+x
            v=a[i]*13+b[i]*10+c[i]*6+rng.uniform(-4,4)
            warm=b[i]*3
            if kind in ("industrial","clinical"):
                unit=128 if kind=="industrial" else 64
                tx,ty=x%unit,y%unit
                edge=min(tx,ty,unit-1-tx,unit-1-ty)
                if edge<2: v-=36 if kind=="industrial" else 23
                elif edge==2: v+=13
                v+=((x//unit*13+y//unit*17)%5-2)*2.2
                v-=max(0,-a[i]-0.25)*15
            elif kind=="roof":
                seam=x%64
                if seam<3: v-=29
                elif seam<6: v+=15
                if y%256<2: v-=12
                v+=math.sin(x*math.tau/16)*3
            elif kind=="wall":
                row=y%64
                col=(x+(32 if (y//64)%2 else 0))%128
                if row<2 or col<2: v-=22
                elif row==2 or col==2: v+=10
                v-=max(0,-b[i]-0.35)*18
            elif kind=="grass":
                v+=c[i]*12
                warm+=a[i]*10
                if rng.random()<0.055: v+=17
            elif kind=="road":
                v+=c[i]*7
                if rng.random()<0.035: v+=20
            out.extend((byte(base[0]+v+warm),byte(base[1]+v),byte(base[2]+v-warm*0.45)))
    return png(N,N,bytes(out))

def stain(seed):
    size=256
    a=noise(seed,12,size)
    b=noise(seed+1,36,size)
    out=bytearray()
    for y in range(size):
        for x in range(size):
            i=y*size+x
            r=math.hypot((x-127.5)/125,(y-127.5)/100)
            fade=max(0,1-r)
            alpha=byte(fade**1.6*(140+a[i]*48+b[i]*26))
            shade=byte(29+a[i]*8+b[i]*6)
            out.extend((shade+5,shade+3,shade,alpha))
    return png(size,size,bytes(out),True)

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text()) if manifest.exists() else {}
    textures={f"env_{kind}.png":surface(kind,2900+i*101) for i,kind in enumerate(("industrial","clinical","wall","roof","grass","road"))}
    textures["env_oil.png"]=stain(931)
    assert len(set(hashlib.sha256(v).hexdigest() for v in textures.values()))==7
    for name, data in textures.items():
        (OUT/name).write_bytes(data)
        report[name]={"source":"tools/generate_environment.py","license":"Original project artwork","author":"COLAPSO","transformation":"seeded periodic noise, material wear and raster encoding","sha256":hashlib.sha256(data).hexdigest()}
        assert data[:8]==b"\x89PNG\r\n\x1a\n"
        print(name,len(data),report[name]["sha256"][:12])
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.31 seven deterministic original raster materials")

if __name__=="__main__":
    main()
