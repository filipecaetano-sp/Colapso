"""Lossless atlas packing with common ground anchor."""
import json
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
m=json.loads((ROOT/"raw.json").read_text())
boxes=[]
raw_files=[]
for direction in m["directions"]:
    for frames in direction["clips"].values():
        for name in frames:
            with Image.open(ROOT/name) as im:
                assert im.size==(m["size"],m["size"]),name
                box=im.convert("RGBA").getchannel("A").getbbox()
                assert box and min(box[:2])>0 and max(box[2:])<m["size"],("clipped or empty frame",name,box)
                boxes.append(box)
                raw_files.append(ROOT/name)
assert len(boxes)==len(m["directions"])*sum(m["clips"].values())==8352
b=(max(0,min(x[0] for x in boxes)-2),max(0,min(x[1] for x in boxes)-2),
   min(m["size"],max(x[2] for x in boxes)+2),min(m["size"],max(x[3] for x in boxes)+2))
w,h=b[2]-b[0],b[3]-b[1]
m["crop"]={"origin":list(b[:2]),"size":[w,h]}
for index,direction in enumerate(m["directions"]):
    for clip,frames in direction["clips"].items():
        atlas=Image.new("RGBA",(w*len(frames),h))
        for i,name in enumerate(frames):
            with Image.open(ROOT/name) as im:
                atlas.paste(im.convert("RGBA").crop(b),(i*w,0))
        name=f"infected_{index:02d}_{clip}.png"
        atlas.save(ROOT/name,compress_level=6)
        direction["clips"][clip]="res://art/infected_generated/"+name
for path in raw_files:
    path.unlink()
(ROOT/"raw.json").unlink()
(ROOT/"infected.json").write_text(json.dumps(m,indent=2))
print("PASS 1440 lossless infected atlases, 8352 frames")
