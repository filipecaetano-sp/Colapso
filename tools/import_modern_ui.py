"""Import the exact reviewed native-resolution UI package before Godot import."""
from pathlib import Path, PurePosixPath
from hashlib import sha256
from io import BytesIO
import json, zipfile, re
from PIL import Image

root = Path("assets/art/ui_modern")
pack = Path("colapso_ui_pack.zip")
expected = "1b4ee1c2551ae8638f432be43d7fe5b07f33205c149492d97b5c62d9beca9014"
if not pack.is_file():
    raise SystemExit("MODERN UI: required reviewed package missing; do not publish incomplete art")
assert sha256(pack.read_bytes()).hexdigest() == expected, "Unexpected UI package bytes"
with zipfile.ZipFile(pack) as z:
    manifest_name = "assets/art/ui_modern/manifest.json"
    manifest = json.loads(z.read(manifest_name))
    assert manifest["schema"] == 1 and len(manifest["assets"]) == 210 and len(manifest["sources"]) == 13
    names = {manifest_name}
    for key, entry in manifest["assets"].items():
        assert re.fullmatch(r"[a-z0-9_]+",key), key
        name = f"assets/art/ui_modern/{key}.png"
        names.add(name)
        payload = z.read(name)
        assert sha256(payload).hexdigest() == entry["sha256"], name
        with Image.open(BytesIO(payload)) as im:
            assert im.mode == "RGBA" and list(im.size) == entry["size"] and im.getbbox(), name
    assert set(z.namelist()) == names and len(z.namelist()) == len(names)
    root.mkdir(parents=True,exist_ok=True)
    for name in names:
        path = root / PurePosixPath(name).name
        path.write_bytes(z.read(name))
print("PASS 0.96.3 reviewed UI package: 210 native RGBA crops, 13 source sheets, manifest and exact hashes")
from refine_modern_ui import refine
refine(root)
