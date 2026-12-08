"""Prepare the original operator concept sheet; no upsampling or new poses."""
from pathlib import Path
import hashlib
import json
import sys
from statistics import median
from PIL import Image, ImageFilter

SOURCE_NAME = 'a_wide_high_resolution_game_asset_sprite_sheet_on.png'
SOURCE_SHA256 = '2854110279c7178f99641175249c84ced9ef3cc683d0392af5e8eda42b8216a0'
PIXEL_SHA256 = '9ba03c7da402c0807c927265326c3586847ca667d009bed061b9162fa43772a9'
X = (0,107,198,297,395,485,580,675,764,858,952,1044,1135,1225,1320,1414,1502,1597,1692,1784,1877,1970,2079)
Y = (0,100,193,281,370,460,550,640,756)
CELL = 128


def extract(crop):
    w,h = crop.size
    pixels = list(crop.getdata())
    edge = [pixels[y*w+x] for y in range(h) for x in range(w) if x<3 or x>=w-3 or y<3 or y>=h-3]
    bg = tuple(median(p[i] for p in edge) for i in range(3))
    difference = [max(abs(p[i]-bg[i]) for i in range(3)) for p in pixels]
    raw = Image.new('L',(w,h))
    raw.putdata([255 if d>=9 else 0 for d in difference])
    closed = raw.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    values = [255 if n else 0 for n in closed.getdata()]
    remaining = {i for i,v in enumerate(values) if v}
    groups = []
    while remaining:
        start = min(remaining)
        remaining.remove(start)
        stack = [start]; group = {start}
        while stack:
            i = stack.pop(); x,y = i%w,i//w
            for dy in (-1,0,1):
                for dx in (-1,0,1):
                    if (dx or dy) and 0<=x+dx<w and 0<=y+dy<h:
                        j=(y+dy)*w+x+dx
                        if j in remaining:
                            remaining.remove(j); group.add(j); stack.append(j)
        groups.append(group)
    if not groups:
        raise ValueError('Empty source pose')
    largest = max(groups,key=len)
    mask = Image.new('L',(w,h))
    mask.putdata([v if i in largest else 0 for i,v in enumerate(values)])
    sprite = crop.convert('RGBA'); sprite.putalpha(mask)
    return sprite.crop(mask.getbbox()),mask.getbbox()


def prepare(source, output):
    if hashlib.sha256(source.read_bytes()).hexdigest()!=SOURCE_SHA256:
        raise ValueError('Unexpected source hash')
    src=Image.open(source).convert('RGB')
    if src.size!=(2079,756):
        raise ValueError('Unexpected source dimensions')
    atlas=Image.new('RGBA',(22*CELL,8*CELL)); sizes=[]; edge=[]
    for row in range(8):
        for col in range(22):
            crop=src.crop((X[col],Y[row],X[col+1],Y[row+1]))
            sprite,b=extract(crop)
            w,h=sprite.size
            if min(w,h)<10 or max(w,h)>124:
                raise ValueError(f'Invalid pose {row},{col}: {w}x{h}')
            if min(b[0],b[1],crop.width-b[2],crop.height-b[3])<1:
                edge.append([row,col])
            atlas.paste(sprite,(col*CELL+(CELL-w)//2,row*CELL+(CELL-h)//2))
            sizes.append((w,h))
    for row in range(8):
        for col in range(22):
            b=atlas.crop((col*CELL,row*CELL,(col+1)*CELL,(row+1)*CELL)).getchannel('A').getbbox()
            if not b or min(b[:2])<2 or max(b[2:])>126:
                raise ValueError(f'Invalid output cell {row},{col}')
    digest=hashlib.sha256(atlas.tobytes()).hexdigest()
    if digest!=PIXEL_SHA256 or edge!=[[0,17],[2,6],[2,7]]:
        raise ValueError('Unexpected extraction output')
    output.parent.mkdir(parents=True,exist_ok=True)
    atlas.save(output)
    report={'frames':len(sizes),'rows':8,'columns':22,'cell':128,'atlas_size':list(atlas.size),'native_width_range':[min(w for w,h in sizes),max(w for w,h in sizes)],'native_height_range':[min(h for w,h in sizes),max(h for w,h in sizes)],'source_edge_contacts':edge,'pixel_sha256':digest,'source_sha256':SOURCE_SHA256,'status':'concept preview only; direction and weapon animation not certified'}
    print(json.dumps(report,indent=2))
    return report


if __name__=='__main__':
    root=Path(__file__).resolve().parents[2]
    src=Path(sys.argv[1]) if len(sys.argv)>1 else root/'assets/art/operator01'/SOURCE_NAME
    out=Path(sys.argv[2]) if len(sys.argv)>2 else root/'build/operator_preview.png'
    prepare(src,out)
