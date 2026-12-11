"""Acquire three approved photographic PBR inputs independently of actor caches."""
import json
from pathlib import Path
from asset_library import fetch_material, digest, SOURCE
from PIL import Image
catalog=json.loads(Path("art/macro_materials.json").read_text())
report={}
for entry in catalog["materials"]:
    assert entry["license"]=="CC0-1.0" and entry["provider"]=="ambientCG"
    directory=SOURCE/entry["id"]
    directory.mkdir(parents=True,exist_ok=True)
    details=fetch_material(entry,directory)
    maps=details["maps"]
    assert {"color","roughness","height"}<=maps.keys()
    hashes={}
    for name,path in maps.items():
        file=SOURCE/path
        with Image.open(file) as image:
            assert min(image.size)>=1024 and max(image.size)<=4096,(name,image.size)
            image.verify()
        hashes[name]=digest(file)
    report[entry["id"]]={**details,"map_sha256":hashes,**entry}
    print("PASS photographed PBR input",entry["source_id"],entry["license"],flush=True)
(SOURCE/"macro_materials_lock.json").write_text(json.dumps({"schema":1,"materials":report},indent=2))
print("PASS macro material provenance and image integrity")
