"""Verify native actor contract, PNG CRC and baseline compatibility."""
import json, math, struct, zlib, sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from operator_pose_v2 import LAYER_CLIPS, CLIP_COUNTS
root=Path("art/operator_v2_generated")
operator=json.loads((root/"operator.json").read_text())
assert operator["visual_revision"]=="military_v2"
assert operator["skin_revision"]=="ranger_anatomical_v5" and operator["source_mesh_polygons"]>=10000
assert operator["boot_profile"]=="asymmetric_rounded_v1"
assert operator["size"]==256 and len(operator["anchor"])==2
if "--standalone" not in sys.argv:
    original=json.loads(Path("art/generated/reception.json").read_text())["operator"]
    assert operator["size"]==original["size"] and operator["anchor"]==original["anchor"] and operator["scale"]==original["scale"]
    assert set(original["clips"]).issubset(operator["clips"])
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
assert len(operator["directions"])==48
assert operator["clips"]==CLIP_COUNTS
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
        expected=set(LAYER_CLIPS[layer])
        assert set(entry[layer])==expected
        for clip in expected:
            count=operator["clips"][clip]
            name=entry[layer][clip]
            assert name.startswith("res://art/operator_v2_generated/") and name == "res://art/operator_v2_generated/"+Path(name).name
            path=root/Path(name).name
            w,h=operator["layer_crops"][layer]["size"]
            assert png_size(path)==(w*count,h),path
            paths.add(path)
assert len(paths)==48*sum(map(len,LAYER_CLIPS.values()))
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
print("PASS military V2 native atlases, 48 directions and combat sockets:",len(paths))
