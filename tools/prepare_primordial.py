"""Extract the uploaded presentation sheet; retain source pixel dimensions."""
import hashlib
from pathlib import Path
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / 'assets/art/primordial01'
SOURCE = FOLDER / 'file_000000005340820ebfc718f6df84c6db.png'
DEST = FOLDER / 'primordial.png'
SOURCE_BLOB = 'abfd16c6e46022e3b348433e0a56153807a62394'
XS = (281,399,516,633,745,861,955,1064,1254)
YS = (102,235,369,504,638,770,899,1034,1170)
COUNTS = (3,3,3,3,3,2,2,3)
CELL = 128


def extract(crop):
    rgb = crop.convert('RGB')
    pixels = list(rgb.getdata())
    core = Image.new('L', rgb.size)
    core.putdata([255 if max(p)>35 and max(p)-min(p)>9 else 0 for p in pixels])
    near = list(core.filter(ImageFilter.MaxFilter(3)).getdata())
    mask = Image.new('L', rgb.size)
    mask.putdata([min(255,max(0,(max(p)-12)*15)) if n else 0 for p,n in zip(pixels,near)])
    # Keep the dominant connected silhouette; reject isolated fragments
    # caused by neighbouring illustrations and the presentation grid.
    w,h=mask.size
    samples=list(mask.getdata())
    remaining={i for i,a in enumerate(samples) if a>0}
    largest=set()
    while remaining:
        start=remaining.pop()
        component={start}
        stack=[start]
        while stack:
            i=stack.pop(); x,y=i%w,i//w
            for dy in (-1,0,1):
                for dx in (-1,0,1):
                    if (dx or dy) and 0<=x+dx<w and 0<=y+dy<h:
                        j=(y+dy)*w+x+dx
                        if j in remaining:
                            remaining.remove(j); component.add(j); stack.append(j)
        if len(component)>len(largest):
            largest=component
    mask.putdata([a if i in largest else 0 for i,a in enumerate(samples)])
    box = mask.getbbox()
    if box is None:
        raise ValueError('Empty pose')
    rgb.putalpha(mask)
    return rgb.crop(box)


def main():
    raw = SOURCE.read_bytes()
    blob = hashlib.sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()
    if blob != SOURCE_BLOB:
        raise ValueError('Unexpected source blob: '+blob)
    src = Image.open(SOURCE).convert('RGB')
    if src.size != (1254,1254):
        raise ValueError('Unexpected source resolution')
    atlas = Image.new('RGBA',(22*CELL,8*CELL))
    for row in range(8):
        col = 0
        for group,count in enumerate(COUNTS):
            x0,x1 = XS[group]+3,XS[group+1]-3
            crop = src.crop((x0,YS[row]+3,x1,YS[row+1]-3))
            if group == 7:
                bounds = [0,1114-x0,1160-x0,crop.width]
            else:
                proj = [0]*crop.width
                for i,p in enumerate(crop.getdata()):
                    if max(p)>35 and max(p)-min(p)>9:
                        proj[i%crop.width] += 1
                bounds=[0]
                for i in range(1,count):
                    expected=round(crop.width*i/count)
                    lo=max(bounds[-1]+12,expected-6)
                    hi=min(crop.width-12,expected+6)
                    bounds.append(min(range(lo,hi+1),key=lambda x:(proj[x],abs(x-expected))))
                bounds.append(crop.width)
            for l,r in zip(bounds,bounds[1:]):
                sprite=extract(crop.crop((l,0,r,crop.height)))
                w,h=sprite.size
                if min(w,h)<10 or max(w,h)>CELL-4:
                    raise ValueError(f'Invalid pose {row}/{col}: {w}x{h}')
                atlas.paste(sprite,(col*CELL+(CELL-w)//2,row*CELL+(CELL-h)//2))
                col+=1
        if col!=22:
            raise ValueError('Invalid pose count')
    atlas.save(DEST,compress_level=6)
    with Image.open(DEST) as check:
        for row in range(8):
            for col in range(22):
                b=check.crop((col*CELL,row*CELL,(col+1)*CELL,(row+1)*CELL)).getchannel('A').getbbox()
                if not b or min(b[:2])<2 or max(b[2:])>CELL-2:
                    raise ValueError(f'Invalid atlas cell {row}/{col}')
    print('PASS primordial 176 native-size extracted poses')
    print(hashlib.sha256(DEST.read_bytes()).hexdigest())

if __name__ == '__main__':
    main()
