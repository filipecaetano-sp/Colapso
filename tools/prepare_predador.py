"""Extract approved Predator poster into the shared 22 x 8 RGBA atlas."""
from pathlib import Path
from PIL import Image, ImageFilter
import hashlib

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "assets/art/predador02/file_000000005e90820e9713dc29f10b9618.png"
OUT = SRC.parent / "predador.png"
SOURCE_SHA256 = "77ae62328c37b7c04c034c8d961131c6c1c720843381ce7c30e7815c8679a2bb"
PIXEL_SHA256 = "b5e6a34b1efc0131c1cd65edd3612a9c56cca052e3f881c99147f11fe1655b94"
X = (365,589,815,1036,1262,1514,1673,1834,2073)
Y = (74,157,238,319,400,475,554,634,726)
COUNTS = (3,3,3,3,3,2,2,3)


def core(pixel):
    r,g,b = pixel
    return max(pixel)>40 and (g>24 or b>23) and not (r>g*2.1 and r>b*2.1 and g<65)


def extract(img):
    w,h = img.size
    px = list(img.getdata())
    strong = Image.new("L",(w,h))
    strong.putdata([255 if core(p) else 0 for p in px])
    near = list(strong.filter(ImageFilter.MaxFilter(3)).getdata())
    vals = [min(255,max(0,(max(p)-12)*12)) if n and not (p[0]>p[1]*2.5 and p[0]>p[2]*2.5 and p[1]<35) else 0 for p,n in zip(px,near)]
    remaining = {i for i,a in enumerate(vals) if a>0}
    comps = []
    while remaining:
        i = remaining.pop()
        q = [i]
        group = {i}
        while q:
            z = q.pop()
            x,y = z%w,z//w
            for dy in (-1,0,1):
                for dx in (-1,0,1):
                    if (dx or dy) and 0<=x+dx<w and 0<=y+dy<h:
                        j = (y+dy)*w+x+dx
                        if j in remaining:
                            remaining.remove(j)
                            group.add(j)
                            q.append(j)
        comps.append(group)
    if not comps:
        raise ValueError("Empty Predator source cell")
    largest = max(comps,key=len)
    mask = Image.new("L",(w,h))
    mask.putdata([a if i in largest else 0 for i,a in enumerate(vals)])
    img.putalpha(mask)
    box = mask.getbbox()
    return img.crop(box),box


def main():
    if hashlib.sha256(SRC.read_bytes()).hexdigest()!=SOURCE_SHA256:
        raise ValueError("Unapproved Predator source")
    src = Image.open(SRC).convert("RGB")
    if src.size!=(2079,756):
        raise ValueError("Predator source dimensions")
    atlas = Image.new("RGBA",(2816,1024))
    sizes = []
    touching = []
    for row in range(8):
        col = 0
        for g,count in enumerate(COUNTS):
            x0,x1 = X[g]+3,X[g+1]-3
            y0,y1 = Y[row]+3,Y[row+1]-3
            group = src.crop((x0,y0,x1,y1))
            proj = [0]*group.width
            for j,p in enumerate(group.getdata()):
                if core(p):
                    proj[j%group.width]+=1
            boundaries = [0]
            for i in range(1,count):
                expected = round(group.width*i/count)
                lo = max(boundaries[-1]+25,expected-14)
                hi = min(group.width-25,expected+14)
                boundaries.append(min(range(lo,hi+1),key=lambda x:(sum(proj[max(0,x-1):x+2]),abs(x-expected))))
            boundaries.append(group.width)
            for l,r in zip(boundaries,boundaries[1:]):
                # East / attack B / last pose: include the verified dark
                # gutter pixel at x=1511, without entering the red divider.
                # Keep the original split selection and all RGBA pixels.
                extension = 1 if (row,col)==(2,14) else 0
                crop = src.crop((x0+l,y0,x0+r+extension,y1))
                sprite,b = extract(crop)
                w,h = sprite.size
                if min(w,h)<10 or max(w,h)>124:
                    raise ValueError(f"Invalid Predator pose {row},{col}: {sprite.size}")
                if min(b[0],b[1],crop.width-b[2],crop.height-b[3])<1:
                    touching.append((row,col))
                atlas.paste(sprite,(col*128+(128-w)//2,row*128+(128-h)//2))
                sizes.append((w,h))
                col+=1
        if col!=22:
            raise ValueError("Predator column count")
    if touching:
        raise ValueError(f"Predator source crop touches a pose: {touching}")
    if len(sizes)!=176 or hashlib.sha256(atlas.tobytes()).hexdigest()!=PIXEL_SHA256:
        raise ValueError("Predator pixel integrity mismatch")
    for row in range(8):
        for col in range(22):
            bounds = atlas.crop((col*128,row*128,(col+1)*128,(row+1)*128)).getchannel("A").getbbox()
            if not bounds or min(bounds[:2])<2 or max(bounds[2:])>126:
                raise ValueError(f"Invalid Predator cell margins {row},{col}")
    atlas.save(OUT,compress_level=6)
    print("PASS predator 176 native-size extracted poses; approved RGBA pixels verified")
    print("Pose dimensions:",min(w for w,h in sizes),max(w for w,h in sizes),min(h for w,h in sizes),max(h for w,h in sizes))
    print("Cells touching original crop edge (visual review):",touching)
    print("Encoded SHA-256:",hashlib.sha256(OUT.read_bytes()).hexdigest())


if __name__ == "__main__":
    main()
