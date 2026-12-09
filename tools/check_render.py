"""Check renderer output before importing into Godot; standard library only."""
import json, math, struct
from pathlib import Path
root=Path("art/generated")
m=json.loads((root/"reception.json").read_text())
def png_size(path):
    h=path.read_bytes()[:33]
    assert h[:8]==b"\x89PNG\r\n\x1a\n" and h[12:16]==b"IHDR",path
    return struct.unpack(">II",h[16:24])
assert m["schema"]==1 and png_size(root/"reception.png")==tuple(m["size"])
assert len(m["colliders"])>=9
assert all(len(c["polygon"])==4 for c in m["colliders"])
assert len(m["operator"]["directions"])==8
for entry in m["operator"]["directions"]:
    assert png_size(root/Path(entry["path"]).name)==(256,256)
    assert math.isfinite(entry["angle"])
assert len(set(d["angle"] for d in m["operator"]["directions"]))==8
assert 0<m["operator"]["scale"]<3
print("PASS Blender PNG dimensions, eight directions and collision manifest")
