"""Validate all five complete authored sectors and original asset references."""
import json
from pathlib import Path
from PIL import Image
from build_macro_sectors import ROOMS,W,H,CW,CH,CELL,reachable,grid,bounds,SPAWN
for room in ROOMS:
    root=Path("art")/f"{room}_macro_generated"
    m=json.loads((root/f"{room}.json").read_text())
    assert m["room_id"]==room and m["size"]==[W,H] and m["visual_revision"]==room+"_macro_v1"
    assert len(m["chunks"])==24 and len(m["portals"])==10
    assert len(m["objects"])>=65 and len({o["id"] for o in m["objects"]})==len(m["objects"])
    assert {tuple(c["rect"]) for c in m["chunks"]}=={(x,y,CW,CH) for x in range(0,W,CW) for y in range(0,H,CH)}
    for c in m["chunks"]:
        with Image.open(root/Path(c["path"]).name) as im:
            assert im.size==(CW,CH)
            im.verify()
    for o in m["objects"]:
        assert Path(o["path"].replace("res://","")).is_file()
        assert len(o["polygon"])==4 and len(o["crop_origin"])==2
    assert sum(o["name"]=="Sealed service door" for o in m["objects"])==1
    for name,expected in [("Evidence terminal",int(room=="laboratory")),("Generator control console",int(room=="generators"))]:
        assert sum(o["name"]==name for o in m["objects"])==expected,(room,name)
    seen,_=reachable(m["objects"])
    assert len(seen)>W//CELL*(H//CELL)*.65
    assert grid(SPAWN) in seen and grid([2400,300]) in seen
    for p in m["portals"]:
        assert grid(p["point"]) in seen
        x,y=p["point"]
        assert all(not (a-70<x<c+70 and b-70<y<d+70) for a,b,c,d in map(bounds,m["objects"]))
    print("PASS macro sector validated",room,flush=True)
print("PASS all five new production sectors, native streaming and navigation")
