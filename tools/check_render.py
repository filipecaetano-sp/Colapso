"""Validate the lossless packed animation atlas dimensions and spatial manifest."""
import json, math, struct
from pathlib import Path
root=Path("art/generated")
m=json.loads((root/"reception.json").read_text())
def png_size(path):
    h=path.read_bytes()[:33]
    assert h[:8]==b"\x89PNG\r\n\x1a\n" and h[12:16]==b"IHDR",path
    return struct.unpack(">II",h[16:24])
assert m["schema"]==2 and png_size(root/"reception.png")==tuple(m["size"])
assert len(m["colliders"])>=9
assert all(len(c["polygon"])==4 for c in m["colliders"])
operator=m["operator"]
assert len(operator["directions"])==8
assert operator["clips"]=={"idle":4,"walk":10,"run":10}
paths=set()
for entry in operator["directions"]:
    assert math.isfinite(entry["angle"])
    for layer in ("upper","lower"):
        for clip,count in operator["clips"].items():
            path=root/Path(entry[layer][clip]).name
            assert png_size(path)==(256*count,256),path
            paths.add(path)
assert len(paths)==48
assert len(set(d["angle"] for d in operator["directions"]))==8
assert 0<operator["scale"]<3
print("PASS Blender PNG dimensions, 48 animation atlases, eight directions and collision manifest")
