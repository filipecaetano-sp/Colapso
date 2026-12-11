"""Pack the separate operator V2 output; do not invalidate reception or enemy caches."""
import json
from pathlib import Path
from PIL import Image
root=Path("art/operator_v2_generated")
path=root/"operator.json"
m=json.loads(path.read_text())
size=m["size"]
# Common crop per layer: remove transparent padding without resampling.
bounds={}
for layer in ("upper","lower"):
    boxes=[]
    for entry in m["directions"]:
        for frames in entry[layer].values():
            for filename in frames:
                with Image.open(root/Path(filename).name) as im:
                    assert im.size==(size,size)
                    box=im.convert("RGBA").getchannel("A").getbbox()
                    assert box,filename
                    boxes.append(box)
    bounds[layer]=(max(0,min(b[0] for b in boxes)-2),max(0,min(b[1] for b in boxes)-2),
                   min(size,max(b[2] for b in boxes)+2),min(size,max(b[3] for b in boxes)+2))
m["layer_crops"]={layer:{"origin":list(b[:2]),"size":[b[2]-b[0],b[3]-b[1]]} for layer,b in bounds.items()}
for i,entry in enumerate(m["directions"]):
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
            name=f"military_v2_{layer}_{i}_{clip}.png"
            atlas.save(root/name,compress_level=6)
            entry[layer][clip]="res://art/operator_v2_generated/"+name
path.write_text(json.dumps(m,indent=2))
print("PASS military V2 lossless operator atlas packing")
