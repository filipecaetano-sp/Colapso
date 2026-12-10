"""Validate the lossless packed animation atlas dimensions and spatial manifest."""
import json, math, struct, zlib
from pathlib import Path
root=Path("art/generated")
m=json.loads((root/"reception.json").read_text())
def png_size(path):
    data=path.read_bytes()
    assert data[:8]==b"\x89PNG\r\n\x1a\n" and data[12:16]==b"IHDR",path
    cursor=8
    ended=False
    while cursor+12<=len(data):
        n=struct.unpack_from(">I",data,cursor)[0]
        end=cursor+12+n
        assert end<=len(data),path
        payload=data[cursor+4:cursor+8+n]
        expected=struct.unpack_from(">I",data,cursor+8+n)[0]
        assert zlib.crc32(payload)==expected,path
        cursor=end
        if payload[:4]==b"IEND":
            ended=True
            break
    assert ended and cursor==len(data),path
    return struct.unpack(">II",data[16:24])
assert m["schema"]==3 and png_size(root/"reception.png")==tuple(m["size"])
assert len(m["colliders"])>=9
assert all(len(c["polygon"])==4 for c in m["colliders"])
assert len(m["objects"])==len(m["colliders"])
assert len(m["objects"])>=20
assert m["visual_revision"]=="quarantine_real_props_v1"
assert {a for o in m["objects"] for a in o.get("asset_ids",[])}=={"office_desk","waiting_chair","wheelchair","storage_shelves","tool_cart","military_crate"}
assert sum(o["kind"]=="movable" for o in m["objects"])==3
assert sum(o["kind"]=="door" for o in m["objects"])==1
assert len({o["id"] for o in m["objects"]})==len(m["objects"])
for entry in m["objects"]:
    x,y=entry["crop_origin"]
    w,h=entry["image_size"]
    assert 0<=x and 0<=y and x+w<=m["size"][0] and y+h<=m["size"][1]
    assert w>0 and h>0 and len(entry["polygon"])==4
    assert png_size(root/Path(entry["path"]).name)==(w,h)
print("PASS independently rendered props, native crops and collision footprints")
operator=m["operator"]
assert len(operator["directions"])==8
assert operator["clips"]=={"idle":4,"walk":10,"run":10}
paths=set()
for entry in operator["directions"]:
    assert math.isfinite(entry["angle"])
    for layer in ("upper","lower"):
        for clip,count in operator["clips"].items():
            name=entry[layer][clip]
            assert name.startswith("res://art/generated/") and name == "res://art/generated/"+Path(name).name
            path=root/Path(name).name
            assert png_size(path)==(256*count,256),path
            paths.add(path)
assert len(paths)==48
assert len(set(d["angle"] for d in operator["directions"]))==8
assert 0<operator["scale"]<3
print("PASS Blender PNG dimensions, 48 animation atlases, eight directions and collision manifest")
