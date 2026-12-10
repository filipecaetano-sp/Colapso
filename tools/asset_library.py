"""Curated acquisition. Only approved CC0 inputs may enter production rendering.
Raw source bundles stay out of Godot and Git; metadata is reproducible and audited.
"""
import argparse, hashlib, json, os, re, shutil, time, urllib.request, urllib.error, zipfile
from pathlib import Path, PurePosixPath
from urllib.parse import urlparse, unquote
ROOT=Path("art/library")
CAT=json.loads((ROOT/"catalog.json").read_text())
SOURCE=Path("art/source_cache")
AGENT="COLAPSO-AssetPipeline/1.0 (game development; Poly Haven and ambientCG credits)"
MAX_FILE=300*1024*1024
MAX_ARCHIVE=1200*1024*1024
HOSTS={"ambientcg.com","www.ambientcg.com","acg-download.struffelproductions.com","api.polyhaven.com","dl.polyhaven.org","dl.polyhaven.com","kenney.nl","www.kenney.nl"}

def safe_relative(value):
    value=unquote(value.replace("\\","/"))
    p=PurePosixPath(value)
    if p.is_absolute() or ".." in p.parts or not p.parts or ":" in value:
        raise ValueError("Unsafe relative path: "+value)
    return Path(*p.parts)

def digest(path,algorithm="sha256"):
    h=hashlib.new(algorithm)
    with path.open("rb") as fd:
        for block in iter(lambda:fd.read(1024*1024),b""): h.update(block)
    return h.hexdigest()

def download(url,path,expected=None,size=None):
    if urlparse(url).scheme!="https" or urlparse(url).hostname not in HOSTS:
        raise ValueError("Unapproved source host: "+url)
    if path.is_file() and expected and digest(path,"md5")==expected and path.stat().st_size==size:
        return
    path.parent.mkdir(parents=True,exist_ok=True)
    temp=path.with_suffix(path.suffix+".part")
    for attempt in range(3):
        try:
            req=urllib.request.Request(url,headers={"User-Agent":AGENT})
            with urllib.request.urlopen(req,timeout=60) as response,temp.open("wb") as fd:
                if urlparse(response.geturl()).scheme!="https": raise ValueError("Non-HTTPS redirect")
                total=0
                while True:
                    block=response.read(1024*1024)
                    if not block: break
                    total+=len(block)
                    if total>MAX_FILE: raise ValueError("File exceeds budget")
                    fd.write(block)
            if size is not None and total!=size: raise ValueError("Size mismatch")
            if expected is not None and digest(temp,"md5")!=expected: raise ValueError("MD5 mismatch")
            temp.replace(path)
            return
        except (OSError,urllib.error.URLError) as exc:
            temp.unlink(missing_ok=True)
            if isinstance(exc,urllib.error.HTTPError) and exc.code not in (429,500,502,503,504): raise
            if attempt==2: raise
            time.sleep(15*(attempt+1))

def safe_extract(archive,directory):
    with zipfile.ZipFile(archive) as z:
        if sum(i.file_size for i in z.infolist())>MAX_ARCHIVE: raise ValueError("Archive expansion budget")
        for i in z.infolist():
            if i.is_dir(): continue
            p=directory/safe_relative(i.filename)
            if i.file_size>MAX_FILE: raise ValueError("Archive member too large")
            p.parent.mkdir(parents=True,exist_ok=True)
            with z.open(i) as src,p.open("wb") as dst: shutil.copyfileobj(src,dst)

def fetch_material(entry,directory):
    archive=directory/"source.zip"
    download(entry["url"],archive)
    safe_extract(archive,directory/"files")
    files=[p for p in (directory/"files").rglob("*") if p.is_file()]
    maps={}
    for key,token in [("color","Color"),("roughness","Roughness"),("height","Displacement"),("normal","NormalGL"),("metalness","Metalness")]:
        matches=[p for p in files if re.search("_"+token+r"\.(jpg|png)$",p.name,re.I)]
        if matches: maps[key]=str(matches[0].relative_to(SOURCE))
    if not {"color","roughness","height"}<=maps.keys(): raise ValueError("Incomplete PBR material: "+entry["id"])
    return {"maps":maps,"archive_sha256":digest(archive)}

def fetch_model(entry,directory):
    info=directory/"api.json"
    download("https://api.polyhaven.com/files/"+entry["source_id"],info)
    data=json.loads(info.read_text())["gltf"]["2k"]["gltf"]
    if not data.get("md5") or not data.get("size"): raise ValueError("Missing upstream integrity metadata")
    name=safe_relative(Path(urlparse(data["url"]).path).name)
    primary=directory/name
    download(data["url"],primary,data["md5"],data["size"])
    includes=data.get("include",{})
    for name,item in includes.items():
        if not item.get("md5") or not item.get("size"): raise ValueError("Missing included file integrity")
        download(item["url"],directory/safe_relative(name),item["md5"],item["size"])
    # Inspect references before Blender loads anything: no absolute paths, remote URLs or missing files.
    document=json.loads(primary.read_text())
    for group in ("buffers","images"):
        for item in document.get(group,[]):
            uri=item.get("uri")
            if uri and not uri.startswith("data:"):
                if urlparse(uri).scheme or not (directory/safe_relative(uri)).is_file(): raise ValueError("Unsafe/missing glTF dependency")
    return {"model":str(primary.relative_to(SOURCE)),"sha256":digest(primary),"included":len(includes)}

def production():
    SOURCE.mkdir(parents=True,exist_ok=True)
    report={}
    for entry in CAT["production"]:
        if entry["license"]!="CC0-1.0" or entry["status"]!="render_input": raise ValueError("Unapproved production input")
        directory=SOURCE/entry["id"]
        directory.mkdir(parents=True,exist_ok=True)
        details=fetch_material(entry,directory) if entry["kind"]=="material" else fetch_model(entry,directory)
        report[entry["id"]]={**details,"provider":entry["provider"],"page":entry["page"],"license":entry["license"]}
        print("PASS acquired",entry["id"])
    (SOURCE/"production_lock.json").write_text(json.dumps(report,indent=2))
    print("PASS all production asset inputs")

def inventory():
    # Separate library acquisition; no raw packs distributed. Download only CC0 ZIPs
    # with exact public provider links; Quaternius links stay in the candidate register.
    result=[]
    for entry in CAT["packs"]:
        row={k:entry[k] for k in ("id","provider","title","status","page","source","license")}
        if entry["method"]=="zip" and entry["raw_redistribution"]:
            try:
                directory=SOURCE/"packs"/entry["id"]
                archive=directory/"source.zip"
                download(entry["source"],archive)
                with zipfile.ZipFile(archive) as z:
                    if sum(x.file_size for x in z.infolist())>MAX_ARCHIVE: raise ValueError("Archive budget")
                    model_names=[i.filename for i in z.infolist() if Path(i.filename).suffix.lower() in (".glb",".gltf",".fbx",".obj",".blend")]
                    for name in model_names: safe_relative(name)
                    row.update(status="downloaded_unreviewed",sha256=digest(archive),model_files=len(model_names),files=model_names)
            except Exception as exc:
                row.update(status="download_failed",error=str(exc))
        else:
            row["status"]="candidate_license_or_delivery_review"
        result.append(row)
        print(row["id"],row["status"],row.get("model_files",""))
    Path("build").mkdir(exist_ok=True)
    Path("build/asset-inventory.json").write_text(json.dumps(result,indent=2))
    if any(r["status"]=="download_failed" for r in result): raise SystemExit("One or more CC0 packs unavailable; see inventory")

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("mode",choices=["production","inventory"])
    args=parser.parse_args()
    production() if args.mode=="production" else inventory()
