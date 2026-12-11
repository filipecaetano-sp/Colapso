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
assert len(operator["directions"])==48
assert operator["clips"]=={"idle":4,"walk":10,"run":10,"strafe_left":12,"strafe_right":12,"fire":4,"reload":8}
paths=set()
assert set(operator["layer_crops"])=={"upper","lower"}
for crop in operator["layer_crops"].values():
    x,y=crop["origin"]; w,h=crop["size"]
    assert 0<=x and 0<=y and w>0 and h>0 and x+w<=256 and y+h<=256
for entry in operator["directions"]:
    assert math.isfinite(entry["angle"])
    assert set(entry["muzzle"])==set(entry["upper"])
    for clip,points in entry["muzzle"].items():
        assert len(points)==operator["clips"][clip]
        assert all(len(p)==2 and all(math.isfinite(v) and abs(v)<=256 for v in p) for p in points)
    assert entry["muzzle"]["fire"][0]!=entry["muzzle"]["fire"][-1]
    assert entry["muzzle"]["reload"][3]!=entry["muzzle"]["reload"][0]
    for layer in ("upper","lower"):
        expected={"idle","walk","run","fire","reload"} if layer=="upper" else {"idle","walk","run","strafe_left","strafe_right"}
        assert set(entry[layer])==expected
        for clip in expected:
            count=operator["clips"][clip]
            name=entry[layer][clip]
            assert name.startswith("res://art/generated/") and name == "res://art/generated/"+Path(name).name
            path=root/Path(name).name
            w,h=operator["layer_crops"][layer]["size"]
            assert png_size(path)==(w*count,h),path
            paths.add(path)
assert len(paths)==480
angles=sorted(d["angle"]%(2*math.pi) for d in operator["directions"])
assert len(set(angles))==48
for a,b in zip(angles,angles[1:]+[angles[0]+2*math.pi]):
    assert abs((b-a)-2*math.pi/48)<.002,(a,b)
assert 0<operator["scale"]<3
# Raw RGBA8 estimate (not actual device VRAM; excludes import compression and mipmaps).
raw_bytes=sum(math.prod(png_size(path))*4 for path in paths)
report={"directions":len(angles),"atlases":len(paths),"rgba8_bytes":raw_bytes,"png_bytes":sum(path.stat().st_size for path in paths)}
(root/"operator_memory_report.json").write_text(json.dumps(report,indent=2))
print("Operator atlas raw RGBA8 estimate: %.2f MiB; PNG: %.2f MiB"%(raw_bytes/1048576,report["png_bytes"]/1048576))
print("PASS Blender PNG dimensions, 480 cropped animation atlases, forty-eight directions and collision manifest")
