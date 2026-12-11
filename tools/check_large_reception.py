"""Validate every chunk, original prop, entrance and reachability before Godot export."""
import json, math
from collections import deque
from pathlib import Path
from PIL import Image
root=Path("art/reception_large_generated")
m=json.loads((root/"reception.json").read_text())
assert m["size"]==[4800,3120] and len(m["chunks"])==24
assert len(m["objects"])>=70 and len({o["id"] for o in m["objects"]})==len(m["objects"])
assert m["schema"]==3 and m["visual_revision"]=="reception_streamed_quarantine_pbr_v2" and len(m["operator"]["directions"])==48
provenance=json.loads((root/"material_provenance.json").read_text())
assert set(provenance["materials"])=={"macro_concrete","macro_tiles","macro_metal"}
for entry in provenance["materials"].values():
    assert entry["license"]=="CC0-1.0" and len(entry["archive_sha256"])==64
    assert {"color","roughness","height"}<=entry["map_sha256"].keys()
    assert all(len(h)==64 for h in entry["map_sha256"].values())
assert len(m["portals"])==10 and {p["kind"] for p in m["portals"]}=={"sewer","duct"}
expected={(x,y,800,780) for x in range(0,4800,800) for y in range(0,3120,780)}
assert {tuple(c["rect"]) for c in m["chunks"]}==expected
for c in m["chunks"]:
    with Image.open(root/Path(c["path"]).name) as im:
        assert im.size==(800,780)
        im.verify()
for o in m["objects"]:
    assert Path(o["path"].replace("res://","")).is_file()
assert sum(o["name"]=="Sealed service door" for o in m["objects"])==1
# Match the runtime navigation's 24px cells and heavy-enemy clearance.
cell=24; w,h=[v//cell for v in m["size"]]; blocked=set()
for o in m["objects"]:
    xs,ys=zip(*o["polygon"])
    lo=(min(xs)-22,min(ys)-22); hi=(max(xs)+22,max(ys)+22)
    for y in range(max(0,math.floor(lo[1]/cell)),min(h,math.floor(hi[1]/cell)+1)):
        for x in range(max(0,math.floor(lo[0]/cell)),min(w,math.floor(hi[0]/cell)+1)):
            if lo[0] <= x*cell+12 < hi[0] and lo[1] <= y*cell+12 < hi[1]:
                blocked.add((x,y))
def grid(p): return tuple(int(v//cell) for v in p)
start=grid(m["spawn"]); assert start not in blocked
seen={start}; q=deque([start])
while q:
    x,y=q.popleft()
    for p in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)):
        if 0<=p[0]<w and 0<=p[1]<h and p not in blocked and p not in seen:
            seen.add(p); q.append(p)
for p in m["portals"]:
    assert grid(p["point"]) in seen,p
assert grid([2400,300]) in seen
assert len(seen)>w*h*.65
print("PASS new reception 24 native chunks, ten physical entrances and reachable wings")
