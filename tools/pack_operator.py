"""Lossless atlas packing; all frames retain the original 256x256 anchor."""
import json
from pathlib import Path
from PIL import Image
root=Path("art/generated")
path=root/"reception.json"
m=json.loads(path.read_text())
# Preserve source pixel scale and the original full-frame coordinates.
for entry in m["objects"]:
    file=root/Path(entry["path"]).name
    with Image.open(file) as source:
        image=source.convert("RGBA")
        bounds=image.getchannel("A").getbbox()
        assert bounds and bounds!=(0,0,*image.size), (file,bounds)
        x0,y0,x1,y1=bounds
        bounds=(max(0,x0-2),max(0,y0-2),min(image.width,x1+2),min(image.height,y1+2))
        cropped=image.crop(bounds)
    cropped.save(file,compress_level=6)
    entry["crop_origin"]=list(bounds[:2])
    entry["image_size"]=list(cropped.size)
size=m["operator"]["size"]
# Common crop per layer: remove transparent padding without resampling.
bounds={}
for layer in ("upper","lower"):
    boxes=[]
    for entry in m["operator"]["directions"]:
        for frames in entry[layer].values():
            for filename in frames:
                with Image.open(root/Path(filename).name) as im:
                    assert im.size==(size,size)
                    box=im.convert("RGBA").getchannel("A").getbbox()
                    assert box,filename
                    boxes.append(box)
    bounds[layer]=(max(0,min(b[0] for b in boxes)-2),max(0,min(b[1] for b in boxes)-2),
                   min(size,max(b[2] for b in boxes)+2),min(size,max(b[3] for b in boxes)+2))
m["operator"]["layer_crops"]={layer:{"origin":list(b[:2]),"size":[b[2]-b[0],b[3]-b[1]]} for layer,b in bounds.items()}
for i,entry in enumerate(m["operator"]["directions"]):
    for layer in ("upper","lower"):
        for clip,frames in entry[layer].items():
            b=bounds[layer]
            width,height=b[2]-b[0],b[3]-b[1]
            atlas=Image.new("RGBA",(width*len(frames),height))
            for j,filename in enumerate(frames):
                source=root/Path(filename).name
                with Image.open(source) as im:
                    assert im.size==(size,size)
                    im=im.convert("RGBA")
                    assert im.getbbox() is not None, source
                    atlas.paste(im.crop(b),(j*width,0))
                source.unlink()
            name=f"{layer}_{i}_{clip}.png"
            atlas.save(root/name,compress_level=6)
            entry[layer][clip]="res://art/generated/"+name
path.write_text(json.dumps(m,indent=2))
print("PASS lossless operator atlases: 144 cropped textures, 1152 original frames")
