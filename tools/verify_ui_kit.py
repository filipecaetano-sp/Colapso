from pathlib import Path
from hashlib import sha256
import json
from PIL import Image
root=Path("assets/art/ui_kit")
manifest=json.loads((root/"regions.json").read_text())
rects=list(manifest["regions"].values())
assert len(rects)==85 and len(set(map(tuple,rects)))==85
w,h=manifest["size"]
for i,(x,y,a,b) in enumerate(rects):
    assert 0<=x<x+a<=w and 0<=y<y+b<=h and a>8 and b>8
    for X,Y,A,B in rects[:i]:
        assert x+a<=X or X+A<=x or y+b<=Y or Y+B<=y
atlas=root/manifest["atlas"]
assert atlas.is_file(), "Approved UI atlas missing"
assert sha256(atlas.read_bytes()).hexdigest()==manifest["sha256"], "UI atlas differs from approved crops"
with Image.open(atlas) as im:
    assert im.size==(w,h) and im.mode=="RGBA"
    for x,y,a,b in rects:
        assert im.crop((x,y,x+a,y+b)).getbbox()
print("PASS 0.93 approved UI atlas 85 nonoverlapping regions")
assert len(list(root.glob("*.svg")))==10
print("PASS 0.93 UI manifest and vector skins")

import re
runtime=Path("systems/ui_atlas.gd").read_text()
registered={name: [int(x),int(y),int(w),int(h)] for name,x,y,w,h in re.findall(r'"([^"]+)": Rect2\((\d+),(\d+),(\d+),(\d+)\)', runtime)}
assert registered==manifest["regions"], "Runtime atlas registry differs from source manifest"
print("PASS 0.94 runtime registry matches every approved atlas crop")
