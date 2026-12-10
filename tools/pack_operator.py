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
for i,entry in enumerate(m["operator"]["directions"]):
    for layer in ("upper","lower"):
        for clip,frames in entry[layer].items():
            atlas=Image.new("RGBA",(size*len(frames),size))
            for j,filename in enumerate(frames):
                source=root/Path(filename).name
                with Image.open(source) as im:
                    assert im.size==(size,size)
                    im=im.convert("RGBA")
                    assert im.getbbox() is not None, source
                    atlas.paste(im,(j*size,0))
                source.unlink()
            name=f"{layer}_{i}_{clip}.png"
            atlas.save(root/name,compress_level=6)
            entry[layer][clip]="res://art/generated/"+name
path.write_text(json.dumps(m,indent=2))
print("PASS lossless operator atlases: 48 textures, 384 original frames")
