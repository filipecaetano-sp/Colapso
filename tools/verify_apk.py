"""Static verification of Gradle output, including launcher alias and unique providers."""
import re, subprocess, sys, zipfile
from build_config import read_config
from operator_contract import OPERATOR_PATH, expected_identity, validate_embedded_operator
from external_infected_contract import read_lock,validate_manifest
from pathlib import Path
apk=Path(sys.argv[1])
aapt=sys.argv[2]
assert apk.is_file() and apk.stat().st_size>1_000_000
badging=subprocess.check_output([aapt,"dump","badging",str(apk)],text=True)
config=read_config()
expected=f"name='com.filipecaetano.colapso.rebuild' versionCode='{config['COLAPSO_VERSION_CODE']}' versionName='{config['COLAPSO_VERSION']}'"
assert expected in badging, f"APK package/version mismatch: expected {expected}"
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
    assert any('training_target.svg' in n and n.endswith('.ctex') for n in names), 'missing target art'
    import json
    manifest_path="art/generated/reception.json"
    spatial=json.loads(z.read("assets/"+manifest_path))
    assert spatial==json.loads(Path(manifest_path).read_text()),"APK embedded spatial manifest differs from validated source"
    assert spatial["schema"]==3 and len(spatial["objects"])>=20
    operator=spatial["operator"]
    assert len(operator["directions"])>0 and set(operator["layer_crops"])=={"upper","lower"}
    for index,direction in enumerate(operator["directions"]):
        assert set(direction["muzzle"])==set(direction["upper"])
        for layer in ("upper","lower"):
            for clip,path in direction[layer].items():
                filename=Path(path).name
                assert any(filename in n and n.endswith(".ctex") for n in names),(layer,index,clip,filename)
    v2=validate_embedded_operator(z,json.loads(Path(OPERATOR_PATH).read_text()),operator,expected_identity())
    infected_path="art/infected_generated/infected.json"
    infected=json.loads(z.read("assets/"+infected_path))
    assert infected==json.loads(Path(infected_path).read_text())
    assert len(infected["directions"])==48 and infected["schema"]==2 and infected["actor"]=="quarantine_infected_v4"
    assert len(infected["clips"])==30
    validate_manifest(infected,read_lock())
    assert z.read("assets/art/infected_generated/credits.txt")==Path("art/infected_generated/credits.txt").read_bytes()
    assert not any("art/external_zombie_sources/" in n for n in names)
    for direction in infected["directions"]:
        for clip,path in direction["clips"].items():
            filename=Path(path).name
            assert any(filename in n and n.endswith(".ctex") for n in names),(clip,filename)
    triage_path="art/triage_generated/triage.json"
    triage=json.loads(z.read("assets/"+triage_path))
    assert triage==json.loads(Path(triage_path).read_text())
    assert triage["room_id"]=="triage" and len(triage["objects"])==20
    assert any("triage.png" in n and n.endswith(".ctex") for n in names)
    for prop in triage["objects"]:
        filename=Path(prop["path"]).name
        assert any(filename in n and n.endswith(".ctex") for n in names),filename
    pharmacy_path="art/pharmacy_generated/pharmacy.json"
    pharmacy=json.loads(z.read("assets/"+pharmacy_path))
    assert pharmacy==json.loads(Path(pharmacy_path).read_text())
    assert pharmacy["room_id"]=="pharmacy" and len(pharmacy["objects"])==20
    assert any("pharmacy.png" in n and n.endswith(".ctex") for n in names)
    for prop in pharmacy["objects"]:
        filename=Path(prop["path"]).name
        assert any(filename in n and n.endswith(".ctex") for n in names),filename
    for room in ("security","generators","ward","laboratory"):
        room_path=f"art/{room}_generated/{room}.json"
        entry=json.loads(z.read("assets/"+room_path))
        assert entry==json.loads(Path(room_path).read_text())
        assert entry["room_id"]==room and len(entry["objects"])==20
        assert any(f"{room}.png" in n and n.endswith(".ctex") for n in names)
        for prop in entry["objects"]:
            filename=Path(prop["path"]).name
            assert any(filename in n and n.endswith(".ctex") for n in names),filename
    large_path="art/ward_large_generated/ward.json"
    large=json.loads(z.read("assets/"+large_path))
    assert large==json.loads(Path(large_path).read_text())
    assert large["size"]==[4800,3120] and len(large["chunks"])==24 and len(large["portals"])==10
    for chunk in large["chunks"]:
        filename=Path(chunk["path"]).name
        assert any(filename in n and n.endswith(".ctex") for n in names),filename
    for room in ("triage","pharmacy","security","generators","laboratory"):
        path=f"art/{room}_macro_generated/{room}.json"
        macro=json.loads(z.read("assets/"+path))
        assert macro==json.loads(Path(path).read_text())
        assert macro["size"]==[4800,3120] and len(macro["chunks"])==24 and len(macro["portals"])==10
        for chunk in macro["chunks"]:
            assert any(Path(chunk["path"]).name in n and n.endswith(".ctex") for n in names)
    production_path="art/reception_large_generated/reception.json"
    production=json.loads(z.read("assets/"+production_path))
    assert production==json.loads(Path(production_path).read_text())
    assert production["size"]==[4800,3120] and len(production["chunks"])==24 and len(production["portals"])==10
    assert production["visual_revision"]=="reception_streamed_quarantine_pbr_v2"
    for room in ("reception","triage","pharmacy","security","generators","ward","laboratory"):
        folder=room+("_large_generated" if room in ("ward","reception") else "_macro_generated")
        path=f"art/{folder}/{room}.json"
        decorated=json.loads(z.read("assets/"+path))
        assert decorated==json.loads(Path(path).read_text())
        assert decorated["scene_revision"]=="authored_atmosphere_v3"
        report=decorated["scene_report"]
        assert report["zones"]==6 and report["wall_overlap"]==0 and report["prop_visual_overlap"]==0
        assert report["placed"]==sum("hd_asset" in p for p in decorated["objects"])
        assert report["placed"]>=6
        assert report["sprite_size_min"]>=68 and report["layout"] and report["wall_material"]
        assert report["wall_projection_px"]==24 and report["structural_details"]>0
        assert report["occluders"]==len(decorated["atmosphere"]["occluders"])>0
        assert report["assets"]==sorted({p["hd_asset"] for p in decorated["objects"] if "hd_asset" in p})
        audio=Path(decorated["atmosphere"]["audio"]).name
        assert any(audio in n and (n.endswith(".sample") or n.endswith(".wav")) for n in names),(room,audio)
        for prop in decorated["objects"]:
            filename=Path(prop["path"]).name
            assert any(filename in n and n.endswith(".ctex") for n in names),(room,filename)
    for key in ("shot","pistol","shotgun"):
        assert any(key+"_0.wav" in n and n.endswith(".sample") for n in names),key
    assert not any("colapso_hd_props.zip" in n for n in names),"Source archive must not enter APK"
    provenance_path="art/reception_large_generated/material_provenance.json"
    assert json.loads(z.read("assets/"+provenance_path))==json.loads(Path(provenance_path).read_text())
    assert not any("art/source_cache/macro_" in n for n in names),"Raw source materials must not enter APK"
    for chunk in production["chunks"]:
        assert any(Path(chunk["path"]).name in n and n.endswith(".ctex") for n in names)
    assert spatial["visual_revision"]=="quarantine_real_props_v1"
    assert len({a for o in spatial["objects"] for a in o.get("asset_ids",[])})==6
    for prop in spatial["objects"]:
        filename=Path(prop["path"]).name
        assert any(filename in n and n.endswith(".ctex") for n in names),filename
print("PASS Android package, CRC, unique provider authorities, launcher, native ABIs and generated art")
