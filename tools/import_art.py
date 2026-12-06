"""Import licensed raster art from fixed source pages; no proprietary APK resources.
Optional assets fail closed to bundled original art, with explicit provenance.
"""
from pathlib import Path
from urllib.request import Request, urlopen
import hashlib, io, json, re, subprocess, tempfile, zipfile
from html.parser import HTMLParser
from urllib.parse import urljoin, unquote, urlparse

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
def convert(blob, name, filters, source, page, license='CC0', author=None):
    with tempfile.TemporaryDirectory() as tmp:
        src=Path(tmp)/"source"; src.write_bytes(blob)
        dst=Path(tmp)/"out.png"
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(src),"-vf",filters,"-frames:v","1","-c:v","png","-threads","1",str(dst)],check=True,timeout=25)
        data=dst.read_bytes()
        if not data.startswith(b"\x89PNG\r\n\x1a\n"): raise ValueError("invalid PNG")
        (OUT/name).write_bytes(data)
        REPORT[name]={"source":source,"page":page,"license":license,"author":author,"transformation":filters,"sha256":hashlib.sha256(data).hexdigest()}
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
def survivor_archive():
    # OGA's displayed filename is Top_Down_Survivor.zip, but Drupal
    # appends a numeric suffix to the actual downloadable filename.
    pages = [
        "https://opengameart.org/content/animated-top-down-survivor-player",
        "https://lpc.opengameart.org/content/animated-top-down-survivor-player",
    ]
    class Links(HTMLParser):
        def __init__(self): super().__init__(); self.links=[]
        def handle_starttag(self,tag,attrs):
            if tag=="a": self.links.append(dict(attrs).get("href",""))
    failures=[]
    for page in pages:
        try:
            html=download(page).decode("utf-8","replace")
            if not re.search(r"creativecommons\.org/licenses/by/3\.0",html,re.I):
                raise ValueError("CC BY 3.0 license not verified")
            links=Links(); links.feed(html)
            urls=list(dict.fromkeys(urljoin(page,x) for x in links.links if re.search(r"/Top_Down_Survivor(?:_\d+)?\.zip$",unquote(urlparse(x).path),re.I)))
            if not urls: raise ValueError("Survivor archive not located")
            for url in urls:
                parsed=urlparse(url)
                if parsed.scheme!="https" or parsed.hostname not in {"opengameart.org","lpc.opengameart.org","www.opengameart.org"}:
                    continue
                try:
                    blob=download(url)
                    if not zipfile.is_zipfile(io.BytesIO(blob)):
                        raise ValueError("Not a ZIP archive")
                    print("Survivor archive:",url,flush=True)
                    return page,url,blob
                except Exception as exc:
                    failures.append(f"{url}: {exc}")
        except Exception as exc:
            failures.append(f"{page}: {exc}")
    raise ValueError("Survivor archive unavailable: "+"; ".join(failures))

def survivor():
    page,url,blob=survivor_archive()
    with zipfile.ZipFile(io.BytesIO(blob)) as archive:
        names=[i.filename for i in archive.infolist() if i.filename.lower().endswith(".png") and i.file_size<4*1024*1024 and "__MACOSX" not in i.filename and re.search(r"\d+\.png$",i.filename,re.I)]
        print("Survivor PNG candidates:",names[:35],flush=True)
        groups={}
        for gun in ["handgun","rifle","shotgun"]:
            for state,count in [("idle",8),("move",8),("shoot",3),("reload",15)]:
                frames=sorted([n for n in names if gun in n.lower() and state in n.lower() and "sheet" not in n.lower()],key=natural)
                if len(frames)<count: raise ValueError(f"Missing {gun}/{state}: {frames[:6]}")
                groups[f"survivor_{gun}_{state}"]=(frames,count,256)
        for state in ["idle","walk","run","strafe_left","strafe_right"]:
            frames=sorted([n for n in names if "feet" in n.lower() and "/"+state+"/" in n.lower() and "sheet" not in n.lower()],key=natural)
            count=1 if state=="idle" else 8
            if len(frames)<count: raise ValueError("Missing feet "+state)
            groups["survivor_feet_"+state]=(frames,count,128)
        for prefix,(frames,count,size) in groups.items():
            for i in range(count):
                n=frames[0 if count==1 else round(i*(len(frames)-1)/(count-1))]
                convert(archive.read(n),f"{prefix}_{i:02}.png",f"format=rgba,scale={size}:{size}:force_original_aspect_ratio=decrease:flags=lanczos,pad={size}:{size}:(ow-iw)/2:(oh-ih)/2:color=black@0",url+"#"+n,page,"CC-BY-3.0","Riley Gombart")
        print("PASS survivor torso and separate feet sequences",flush=True)
def material(asset,filename):
    page="https://ambientcg.com/view?id="+asset
    if b"CC0" not in download(page): raise ValueError("material license not verified")
    url="https://ambientcg.com/get?file="+asset+"_1K-JPG.zip"
    with zipfile.ZipFile(io.BytesIO(download(url))) as archive:
        names=[i.filename for i in archive.infolist() if re.search(r"_Color\.(jpg|jpeg)$",i.filename,re.I) and i.file_size<8*1024*1024]
        if len(names)!=1: raise ValueError("missing material color map")
        convert(archive.read(names[0]),filename,"scale=512:512:flags=lanczos,format=rgba",url+"#"+names[0],page)
def concrete():
    material("Concrete007","concrete_hd.png")
def interior():
    material("Concrete031","interior_hd.png")
def weapon_previews():
    page="https://opengameart.org/content/2d-guns"
    cc0(page)
    url="https://opengameart.org/sites/default/files/guns_gameassets.zip"
    with zipfile.ZipFile(io.BytesIO(download(url))) as archive:
        names=[i.filename for i in archive.infolist() if i.filename.lower().endswith(".png") and i.file_size<4*1024*1024 and "__MACOSX" not in i.filename]
        print("Weapon preview candidates:",names[:45],flush=True)
        for kind,pattern in [("pistol",r"pistol"),("smg",r"smg|submachine"),("shotgun",r"shotgun"),("rifle",r"assaultrifle"),("revolver",r"revolver"),("sniper",r"sniper")]:
            candidates=[n for n in names if re.search(pattern,Path(n).stem,re.I) and not re.search(r"sheet|bullet|magazine|ammo",Path(n).stem,re.I)]
            if not candidates: raise ValueError("Missing weapon preview "+kind)
            n=sorted(candidates,key=lambda n:(len(Path(n).stem),n))[0]
            convert(archive.read(n),"preview_"+kind+".png","format=rgba,scale=384:144:force_original_aspect_ratio=decrease:flags=lanczos,pad=384:144:(ow-iw)/2:(oh-ih)/2:color=black@0",url+"#"+n,page,"CC0","Kay Lousberg")
for action in [asphalt,zombie,survivor,concrete,interior,weapon_previews]:
    try: action()
    except Exception as exc:
        print("ART FALLBACK",action.__name__,str(exc),flush=True)
        prefix={asphalt:"asphalt_hd",zombie:"zombie_",survivor:"survivor_",concrete:"concrete_hd",interior:"interior_hd",weapon_previews:"preview_"}[action]
        for p in OUT.glob(prefix+"*.png"):
            p.unlink()
            REPORT.pop(p.name,None)
(OUT/"provenance.json").write_text(json.dumps(REPORT,indent=2),encoding="utf-8")
print("Imported raster art:",len(REPORT),flush=True)
# The survivor is a release criterion, not an optional improvement.
# Retain runtime fallback for local development but do not publish a build
# that silently omits the entire animation family.
if len([name for name in REPORT if name.startswith("preview_")]) != 6:
    raise SystemExit("ERROR: expected six licensed weapon previews; release blocked")
if len([name for name in REPORT if name.startswith("survivor_")]) != 135:
    raise SystemExit("ERROR: expected 135 licensed survivor frames; release blocked")
