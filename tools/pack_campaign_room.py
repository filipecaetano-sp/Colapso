"""Crop independent room prop images once, preserving source pixels and anchor."""
import json
from pathlib import Path
from PIL import Image
import sys
room=sys.argv[1]
assert room in ("security","generators")
root=Path("art")/(room+"_generated")
path=root/(room+".json")
m=json.loads(path.read_text())
for entry in m["objects"]:
    file=root/Path(entry["path"]).name
    with Image.open(file) as source:
        image=source.convert("RGBA")
        assert image.size==(1600,1040)
        bounds=image.getchannel("A").getbbox()
        assert bounds and bounds!=(0,0,*image.size),(file,bounds)
        x0,y0,x1,y1=bounds
        crop=(max(0,x0-2),max(0,y0-2),min(image.width,x1+2),min(image.height,y1+2))
        cropped=image.crop(crop)
    cropped.save(file,compress_level=6)
    entry["crop_origin"]=list(crop[:2])
    entry["image_size"]=list(cropped.size)
path.write_text(json.dumps(m,indent=2))
print("PASS lossless",room,"prop crops")
