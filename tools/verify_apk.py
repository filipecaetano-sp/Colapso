"""Static verification of Gradle output, including launcher alias and unique providers."""
import re, subprocess, sys, zipfile
from pathlib import Path
apk=Path(sys.argv[1])
aapt=sys.argv[2]
assert apk.is_file() and apk.stat().st_size>1_000_000
badging=subprocess.check_output([aapt,"dump","badging",str(apk)],text=True)
assert "name='com.filipecaetano.colapso.rebuild' versionCode='10' versionName='0.0.10'" in badging
assert "sdkVersion:'24'" in badging and "targetSdkVersion:'35'" in badging
manifest=subprocess.check_output([aapt,"dump","xmltree",str(apk),"AndroidManifest.xml"],text=True)
assert "android.intent.action.MAIN" in manifest and "android.intent.category.LAUNCHER" in manifest
authorities=re.findall(r'android:authorities[^=]*="([^"]+)"',manifest)
assert len(authorities)==len(set(authorities)),authorities
assert "com.filipecaetano.colapso.rebuild.fileprovider" in authorities
with zipfile.ZipFile(apk) as z:
    assert z.testzip() is None
    names=set(z.namelist())
    assert len(names)==len(z.namelist())
    for abi in ("arm64-v8a","x86_64"):
        assert any(n.startswith("lib/"+abi+"/") and n.endswith(".so") and "godot" in n for n in names),abi
    assert any("reception" in n and n.endswith(".ctex") for n in names), "missing rendered environment"
    for layer in ("upper","lower"):
        for i in range(48):
            for clip in (("idle","walk","run","fire","reload") if layer=="upper" else ("idle","walk","run","strafe_left","strafe_right")):
                assert any(f"{layer}_{i}_{clip}.png" in n and n.endswith(".ctex") for n in names),(layer,i,clip)
    assert any('training_target.svg' in n and n.endswith('.ctex') for n in names), 'missing target art'
    import json
    spatial=json.loads(z.read("assets/art/generated/reception.json"))
    assert spatial["schema"]==3 and len(spatial["objects"])>=20
    assert len(spatial["operator"]["directions"])==48 and set(spatial["operator"]["layer_crops"])=={"upper","lower"}
    assert all(set(d["muzzle"])==set(d["upper"]) for d in spatial["operator"]["directions"])
    assert spatial["visual_revision"]=="quarantine_real_props_v1"
    assert len({a for o in spatial["objects"] for a in o.get("asset_ids",[])})==6
    for prop in spatial["objects"]:
        filename=Path(prop["path"]).name
        assert any(filename in n and n.endswith(".ctex") for n in names),filename
print("PASS Android package, CRC, unique provider authorities, launcher, native ABIs and generated art")
