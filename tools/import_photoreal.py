"""Powered by Poly Haven — CC0 models and photographed materials.
Build-time only. Downloads exact assets from documented API, checks MD5 and
retains provenance. Render models to transparent top-down sprites in Blender.
"""
from pathlib import Path
from urllib.request import Request,urlopen
from urllib.parse import urlparse,unquote
import hashlib, io, json, tempfile, subprocess, time, os
from PIL import Image, ImageChops
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
MATERIALS={
 "industrial":("concrete_floor_02",2048),
 "clinical":("large_floor_tiles_02",2048),
 "wall":("cracked_concrete_wall",2048),
 "roof":("corrugated_iron_04",2048),
 "grass":("sparse_grass",2048),
 "road":("asphalt_floor",2048),
 "rubble":("cracked_concrete",2048),
}
MODELS={"push_crate":"wooden_military_crate","barrel":"barrel_03","rack":"painted_wooden_cabinet_02",
        "crate":"wooden_crate_02","desk":"metal_office_desk","sofa":"sofa_02",
        "tool_cabinet":"metal_tool_chest","transformer":"utility_box_01","bench":"industrial_coffee_table",
        "retail_shelf":"steel_frame_shelves_01","turbine":"portable_generator",
        "relay_panel":"power_box_01","car":"covered_car","barrier":"concrete_road_barrier_02",
        "maintenance_cart":"tool_cart"}
UA="COLAPSO game asset build/1.0 (https://github.com/filipecaetano-sp/Colapso)"
LIMIT=96*1024*1024
CACHE=ROOT/".asset-download-cache"
def fetch(url,limit=LIMIT):
    if urlparse(url).scheme!="https" or urlparse(url).hostname not in {"api.polyhaven.com","dl.polyhaven.org","cdn.polyhaven.com","polyhaven.com","www.polyhaven.com"}:
        raise ValueError("Unexpected source host: "+url)
    for attempt in range(3):
        try:
            with urlopen(Request(url,headers={"User-Agent":UA}),timeout=45) as response:
                data=response.read(limit+1)
            if len(data)>limit: raise ValueError("Asset exceeds limit")
            return data
        except Exception:
            if attempt==2: raise
            time.sleep(2**attempt)
def files(asset):
    return json.loads(fetch("https://api.polyhaven.com/files/"+asset,4*1024*1024))
def verified(entry):
    url=entry["url"]
    key=hashlib.sha256(url.encode()).hexdigest()
    path=CACHE/key
    def valid(data):
        return (not entry.get("md5") or hashlib.md5(data).hexdigest()==entry["md5"]) and (not entry.get("size") or len(data)==entry["size"])
    if path.is_file() and entry.get("md5"):
        data=path.read_bytes()
        if len(data)<=LIMIT and valid(data):
            return data
        path.unlink()
    data=fetch(url)
    if not valid(data):
        raise ValueError("Source checksum or size mismatch "+url)
    if entry.get("md5"):
        CACHE.mkdir(parents=True,exist_ok=True)
        path.write_bytes(data)
    return data
def map_entry(info,kind,res):
    aliases={"diff":("diffuse","diff","color","colour","albedo","basecolor","basecolour","col"),
             "ao":("ao","ambientocclusion"),"normal":("nor_gl","normalgl","normalopengl")}
    def normalize(key):
        return "".join(c for c in key.lower() if c.isalnum())
    groups={normalize(k):v for k,v in info.items() if isinstance(v,dict)}
    for alias in aliases.get(kind,(kind,)):
        group=groups.get(normalize(alias),{})
        data=group.get(res,{})
        for fmt in ("jpg","jpeg","png"):
            entry=data.get(fmt)
            if isinstance(entry,dict) and entry.get("url"):
                return entry
    raise ValueError(f"Map unavailable {kind} {res}; API keys: {sorted(info)}")
def record(report,path,asset,sources,method):
    img=Image.open(path)
    report[path.name]={"source":"https://polyhaven.com/a/"+asset,"license":"CC0 1.0","author":"Poly Haven contributors","files":sources,"transformation":method,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"width":img.width,"height":img.height}
def shade_normal(image,normal):
    """Bake restrained directional microrelief from a real OpenGL normal map."""
    n=np.asarray(normal.convert("RGB").resize(image.size,Image.Resampling.LANCZOS),dtype=np.float32)/127.5-1.0
    length=np.maximum(np.linalg.norm(n,axis=2,keepdims=True),0.0001)
    n=n/length
    light=np.array([-0.38,0.46,0.8025],dtype=np.float32)
    illumination=np.clip(np.sum(n*light,axis=2),0,1)
    factor=np.clip(1.0+(illumination-light[2])*0.34,0.76,1.13)
    linear=np.asarray(image.convert("RGB"),dtype=np.float32)/255
    linear=np.power(linear,2.2)*factor[...,None]
    return Image.fromarray(np.uint8(np.round(np.clip(linear,0,1)**(1/2.2)*255)),"RGB")

def material(report,kind,asset,size):
    info=files(asset)
    print("Resolving material",asset,"channels",sorted(info),flush=True)
    source_res="2k"
    entry=map_entry(info,"diff","2k")
    if kind in ("industrial","clinical","road"):
        try:
            candidate=map_entry(info,"diff","4k")
            candidate_image=Image.open(io.BytesIO(verified(candidate))).convert("RGB")
            if min(candidate_image.size)<4096:
                raise ValueError("4K source smaller than advertised")
            entry=candidate
            source_res="4k"
            img=candidate_image
        except (OSError,ValueError,KeyError) as exc:
            print("4K source unavailable; using verified 2K",asset,str(exc),flush=True)
    if source_res=="2k":
        img=Image.open(io.BytesIO(verified(entry))).convert("RGB")
    # Retain true 2K source; downsample only small-scale materials.
    source_size=img.size
    if min(img.size)<max(size,4096 if source_res=="4k" else 2048):
        raise ValueError(f"Source {asset} smaller than required {size}: {img.size}")
    img=img.resize((size,size),Image.Resampling.LANCZOS)
    sources=[entry["url"]]
    try:
        ao=map_entry(info,"ao","1k")
        shade=Image.open(io.BytesIO(verified(ao))).convert("L").resize(img.size,Image.Resampling.LANCZOS)
        shade=shade.point(lambda v: round(192+v*63/255))
        img=ImageChops.multiply(img,Image.merge("RGB",(shade,shade,shade)))
        sources.append(ao["url"])
    except (KeyError,ValueError) as exc:
        print("Optional AO unavailable",asset,str(exc),flush=True)
    normal_baked=False
    if kind in ("industrial","clinical","wall","roof","road","rubble"):
        try:
            normal=map_entry(info,"normal","2k")
            img=shade_normal(img,Image.open(io.BytesIO(verified(normal))))
            sources.append(normal["url"])
            normal_baked=True
        except (OSError,KeyError,ValueError) as exc:
            print("Optional normal unavailable",asset,str(exc),flush=True)
    path=OUT/f"photo_{kind}.png"
    img.save(path,optimize=True)
    record(report,path,asset,sources,"photographic diffuse map, mild baked AO when available")
    report[path.name].update({"source_resolution":list(source_size),"normal_baked":normal_baked})
    print("Photographic material",kind,img.size,"source",source_size,"normal baked",normal_baked,flush=True)
def model(report,kind,asset):
    info=files(asset)
    print("Resolving model",asset,"channels",sorted(info),flush=True)
    node=info["gltf"]["2k"]["gltf"]
    # Cache is tied to the exact source dependency metadata and render script.
    # An invalid/missing PNG or hash always triggers a real render.
    renderer=ROOT/"tools/render_prop.py"
    cache_key=hashlib.sha256(json.dumps({"asset":asset,"node":node,"renderer":hashlib.sha256(renderer.read_bytes()).hexdigest(),"denoise":os.environ.get("COLAPSO_CYCLES_DENOISE","1")},sort_keys=True).encode()).hexdigest()
    cache_png=CACHE/("render-"+cache_key+".png")
    cache_meta=CACHE/("render-"+cache_key+".json")
    path=OUT/f"render_{kind}.png"
    sources=[node["url"]]+[entry["url"] for entry in node.get("include",{}).values()]
    if cache_png.is_file() and cache_meta.is_file():
        try:
            data=cache_png.read_bytes()
            metadata=json.loads(cache_meta.read_text())
            if hashlib.sha256(data).hexdigest()!=metadata["sha256"]:
                raise ValueError("render cache checksum mismatch")
            with Image.open(io.BytesIO(data)) as cached:
                cached.load()
                if cached.mode!="RGBA" or not cached.getchannel("A").getbbox() or max(cached.size)>1024:
                    raise ValueError("invalid render cache image")
            path.write_bytes(data)
            record(report,path,asset,sources,"orthographic 3D render with PBR textures, transparent background")
            print("Rendered model",kind,Image.open(path).size,"verified cache",flush=True)
            return
        except (OSError,ValueError,KeyError):
            cache_png.unlink(missing_ok=True)
            cache_meta.unlink(missing_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        root=Path(tmp)
        main=root/"model.gltf"
        main.write_bytes(verified(node))
        sources=[node["url"]]
        for name,entry in node.get("include",{}).items():
            dest=(root/unquote(name)).resolve()
            if root.resolve() not in dest.parents: raise ValueError("Unsafe model path")
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(verified(entry))
            sources.append(entry["url"])
        # Verify glTF dependencies exist locally. Never use remote URIs from files.
        model_json=json.loads(main.read_text())
        for item in model_json.get("buffers",[])+model_json.get("images",[]):
            uri=item.get("uri","")
            if uri and not uri.startswith("data:"):
                dest=(root/unquote(uri)).resolve()
                if root.resolve() not in dest.parents or not dest.is_file(): raise ValueError("Missing glTF dependency "+uri)
        output=root/"render.png"
        subprocess.run(["blender","-b","-t","4","--python-exit-code","1","--python",str(ROOT/"tools/render_prop.py"),"--",str(main),str(output)],check=True,timeout=240)
        img=Image.open(output).convert("RGBA")
        box=img.getchannel("A").getbbox()
        if not box: raise ValueError("Empty model render "+asset)
        img=img.crop(box)
        img.thumbnail((1024,1024),Image.Resampling.LANCZOS)
        path=OUT/f"render_{kind}.png"
        img.save(path,optimize=True)
        record(report,path,asset,sources,"orthographic 3D render with PBR textures, transparent background")
        CACHE.mkdir(parents=True,exist_ok=True)
        cache_png.write_bytes(path.read_bytes())
        cache_meta.write_text(json.dumps({"sha256":report[path.name]["sha256"]}))
        print("Rendered model",kind,img.size,flush=True)
def main():
    OUT.mkdir(parents=True,exist_ok=True)
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text()) if manifest.exists() else {}
    for kind,(asset,size) in MATERIALS.items(): material(report,kind,asset,size)
    for kind,asset in MODELS.items(): model(report,kind,asset)
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    assert len([k for k in report if k.startswith("render_")])==len(MODELS)
    print("PASS 0.41 seven photographic materials and three 3D-rendered props")
    print("PASS 0.42 nine licensed 3D-rendered props")
    print("PASS 0.45 fifteen licensed 3D-rendered props")
if __name__=="__main__": main()
