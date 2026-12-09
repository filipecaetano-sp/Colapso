"""Verify final APK content, not just source imports."""
from pathlib import Path
import sys,json,zipfile,re
apk=Path(sys.argv[1])
expected=json.loads(Path("assets/art/ui_modern/manifest.json").read_text())
with zipfile.ZipFile(apk) as z:
    names=set(z.namelist())
    prefix="assets/assets/art/ui_modern/"
    packed=json.loads(z.read(prefix+"manifest.json"))
    assert packed==expected
    ids=set(re.findall(r"^"+re.escape(prefix)+r"([a-z0-9_]+)\.png\.import$", "\n".join(names),re.M))
    assert ids==set(expected["assets"]) and len(ids)==210,(len(ids),set(expected["assets"])-ids)
    for key in ids:
        remap=z.read(prefix+key+".png.import").decode()
        paths=re.findall(r'"(res://\.godot/imported/[^"]+\.ctex)"',remap)
        assert paths,key
        for p in set(paths):
            assert "assets/"+p[6:] in names,(key,p)
    assert "assets/colapso_ui_pack.zip" not in names
print(f"PASS 0.96.4 {apk.name}: 210 compiled UI textures and corrected manifest packaged")
