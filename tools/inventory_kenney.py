"""Inventory actual CC0 GLB models using a pinned third-party Kenney mirror.
Do not import or approve geometry based on inventory alone.
"""
import json,subprocess,struct,hashlib
from pathlib import Path
ROOT=Path("art/source_cache/kenney_mirror")
URL="https://github.com/shorepine/kenney.git"
PIN="3694c6879e487c108f55677be7dd2ca75b07cc3b"
KITS={"k_furniture":"furniture","k_industrial":"city-industrial","k_factory":"factory","k_survival":"survival"}
def git(*args):
    return subprocess.check_output(["git","-C",str(ROOT),*args],text=True).strip()
def inspect_glb(p,kit_root):
    b=p.read_bytes()
    assert len(b)>=20 and struct.unpack_from("<4sII",b)==(b"glTF",2,len(b)),p
    n,chunk=struct.unpack_from("<II",b,12)
    assert chunk==0x4E4F534A and n+20<=len(b),p
    data=json.loads(b[20:20+n])
    assert data.get("meshes"),p
    dependencies=[]
    for entry in data.get("images",[])+data.get("buffers",[]):
        uri=entry.get("uri","")
        if not uri or uri.startswith("data:"): continue
        dep=(p.parent/uri).resolve()
        assert dep.is_relative_to(kit_root.resolve()) and dep.is_file(),(p,uri)
        dependencies.append(str(dep.relative_to(kit_root.resolve())))
    return {"path":str(p.relative_to(ROOT)),"sha256":hashlib.sha256(b).hexdigest(),"bytes":len(b),"dependencies":dependencies}
def main():
    ROOT.mkdir(parents=True,exist_ok=True)
    if not (ROOT/".git").exists():
        git("init")
        git("remote","add","origin",URL)
    git("sparse-checkout","init","--no-cone")
    patterns=["/LICENSE.txt","/README.md","/3d/kits.tsv"]+["/3d/"+k+"/" for k in KITS.values()]
    git("sparse-checkout","set","--no-cone",*patterns)
    git("fetch","--depth=1","--filter=blob:none","origin",PIN)
    git("checkout","--detach",PIN)
    assert git("rev-parse","HEAD")==PIN
    license=(ROOT/"LICENSE.txt").read_text()
    assert "CC0" in license or "Creative Commons Zero" in license
    catalog=json.loads(Path("art/library/catalog.json").read_text())
    results=[]
    for entry in catalog["packs"]:
        row={k:entry[k] for k in ("id","title","provider","license","page","source")}
        if entry["id"] in KITS:
            folder=ROOT/"3d"/KITS[entry["id"]]
            models=[inspect_glb(p,folder) for p in sorted(folder.rglob("*.glb"))]
            assert models,folder
            row.update(status="downloaded_unreviewed",mirror=URL,commit=PIN,model_files=len(models),files=models)
            print("PASS acquired and inspected",entry["id"],len(models),"GLB files")
        else:row["status"]="candidate_license_or_delivery_review"
        results.append(row)
    Path("build").mkdir(exist_ok=True)
    Path("build/asset-inventory.json").write_text(json.dumps(results,indent=2))
    print("PASS inventory",sum(r.get("model_files",0) for r in results),"actual GLB files; not artistically approved")
if __name__=="__main__":main()
