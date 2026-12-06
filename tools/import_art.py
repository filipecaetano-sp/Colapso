"""Import licensed raster art from fixed source pages; no proprietary APK resources.
Optional assets fail closed to bundled original art, with explicit provenance.
"""
from pathlib import Path
from urllib.request import Request, urlopen
import hashlib, io, json, re, subprocess, tempfile, zipfile

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
OUT.mkdir(parents=True,exist_ok=True)
REPORT={}
def download(url):
    with urlopen(Request(url,headers={"User-Agent":"Colapso art importer/1.0"}),timeout=30) as response:
        data=response.read(24*1024*1024+1)
    if len(data)>24*1024*1024: raise ValueError("oversized asset")
    return data
def cc0(page):
    if b"creativecommons.org/publicdomain/zero/1.0" not in download(page):
        raise ValueError("CC0 license verification failed")
def convert(blob, name, filters, source, page):
    with tempfile.TemporaryDirectory() as tmp:
        src=Path(tmp)/"source"; src.write_bytes(blob)
        dst=Path(tmp)/"out.png"
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(src),"-vf",filters,"-frames:v","1","-c:v","png","-threads","1",str(dst)],check=True,timeout=25)
        data=dst.read_bytes()
        if not data.startswith(b"\x89PNG\r\n\x1a\n"): raise ValueError("invalid PNG")
        (OUT/name).write_bytes(data)
        REPORT[name]={"source":source,"page":page,"license":"CC0","sha256":hashlib.sha256(data).hexdigest()}
def natural(s):
    return [int(x) if x.isdigit() else x.lower() for x in re.split(r"(\d+)",s)]
def asphalt():
    page="https://opengameart.org/content/asphalt-road-texture-free"
    url="https://opengameart.org/sites/default/files/asphalt_road_2_1.jpg"
    cc0(page)
    convert(download(url),"asphalt_hd.png","scale=512:512:flags=lanczos,format=rgba",url,page)
def zombie():
    page="https://opengameart.org/node/36209"
    url="https://opengameart.org/sites/default/files/tds_zombie.zip"
    cc0(page)
    with zipfile.ZipFile(io.BytesIO(download(url))) as archive:
        names=[i.filename for i in archive.infolist() if i.filename.lower().endswith(".png") and i.file_size<4*1024*1024 and "__MACOSX" not in i.filename]
        print("Licensed zombie PNG candidates:",names[:30],flush=True)
        groups={}
        for state,pattern in [("idle","idle"),("walk","move|walk"),("attack","attack")]:
            frames=[n for n in names if re.search(pattern,n,re.I) and re.search(r"\d+\.png$",n,re.I)]
            frames=sorted(frames,key=natural)
            if len(frames)<4: raise ValueError("Cannot safely identify individual "+state+" frames: "+str(frames[:10]))
            groups[state]=frames
        for state,frames in groups.items():
            for i in range(8):
                n=frames[round(i*(len(frames)-1)/7)]
                convert(archive.read(n),f"zombie_{state}_{i:02}.png","format=rgba,scale=256:256:force_original_aspect_ratio=decrease:flags=lanczos,pad=256:256:(ow-iw)/2:(oh-ih)/2:color=black@0",url+"#"+n,page)
        print("PASS 24 imported zombie animation frames",flush=True)
for action in [asphalt,zombie]:
    try: action()
    except Exception as exc:
        print("ART FALLBACK",action.__name__,str(exc),flush=True)
        prefix="asphalt_hd" if action==asphalt else "zombie_"
        for p in OUT.glob(prefix+"*.png"):
            p.unlink()
            REPORT.pop(p.name,None)
(OUT/"provenance.json").write_text(json.dumps(REPORT,indent=2),encoding="utf-8")
print("Imported raster art:",len(REPORT),flush=True)
