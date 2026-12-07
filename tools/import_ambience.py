"""Additional CC0 environmental recordings/loops from OpenGameArt.
Verify source license, decode to compact stereo WAV (ambient) and mono WAV
(footsteps), preserve actual source provenance; do not synthesize replacements.
"""
from pathlib import Path
from urllib.request import Request,urlopen
from urllib.parse import urljoin,urlparse,unquote
from html.parser import HTMLParser
import re,io,json,hashlib,subprocess,tempfile,zipfile,wave,shutil
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/audio/generated"
LIMIT=48*1024*1024
class Links(HTMLParser):
    def __init__(self): super().__init__();self.links=[]
    def handle_starttag(self,tag,attrs):
        if tag=="a": self.links.append(dict(attrs).get("href",""))
def get(url):
    with urlopen(Request(url,headers={"User-Agent":"COLAPSO CC0 ambience importer/1.0"}),timeout=40) as response: data=response.read(LIMIT+1)
    if len(data)>LIMIT: raise ValueError("Oversized audio asset")
    return data
AUDIO_SUFFIXES=(".wav",".ogg",".mp3",".flac")
MAX_CLIP=16*1024*1024

def seven_zip_clips(blob,url):
    """Read audio members to stdout; never extract archive paths to disk."""
    executable=shutil.which("7zz") or shutil.which("7z")
    if not executable: raise RuntimeError("7-Zip executable required")
    with tempfile.TemporaryDirectory() as tmp:
        archive=Path(tmp)/"source.7z"
        archive.write_bytes(blob)
        listing=subprocess.run([executable,"l","-slt","-ba","--",str(archive)],
                               check=True,capture_output=True,text=True,timeout=30).stdout
        result=[]
        total=0
        for block in re.split(r"\r?\n\s*\r?\n",listing):
            fields=dict(line.split(" = ",1) for line in block.splitlines() if " = " in line)
            name=fields.get("Path","")
            if not name.lower().endswith(AUDIO_SUFFIXES) or fields.get("Folder")=="+":
                continue
            size=int(fields.get("Size","0"))
            if not 0<size<MAX_CLIP: continue
            total+=size
            if total>LIMIT or len(result)>=128:
                raise ValueError("7z audio archive exceeds budget")
            raw=subprocess.run([executable,"x","-so","-spd","--",str(archive),name],
                               check=True,capture_output=True,timeout=30).stdout
            if len(raw)!=size: raise ValueError("7z member size mismatch: "+name)
            result.append((url+"#"+name,raw))
        return result

def samples(page):
    html=get(page).decode("utf-8","replace")
    if not re.search(r"creativecommons\.org/publicdomain/zero/1\.0",html,re.I): raise ValueError("CC0 not verified: "+page)
    parser=Links();parser.feed(html)
    urls=list(dict.fromkeys(urljoin(page,x) for x in parser.links if x))
    urls=[u for u in urls if urlparse(u).hostname in {"opengameart.org","www.opengameart.org","lpc.opengameart.org"} and "/sites/default/files/" in u and re.search(r"\.(wav|ogg|mp3|flac|zip|7z)$",unquote(urlparse(u).path),re.I)]
    if not urls: raise ValueError("No audio downloads: "+page)
    result=[]
    for url in urls[:6]:
        blob=get(url)
        if zipfile.is_zipfile(io.BytesIO(blob)):
            with zipfile.ZipFile(io.BytesIO(blob)) as z:
                for info in z.infolist():
                    if info.file_size<16*1024*1024 and not info.filename.startswith("__MACOSX") and info.filename.lower().endswith(AUDIO_SUFFIXES):
                        result.append((url+"#"+info.filename,z.read(info)))
        elif blob.startswith(b"7z\xbc\xaf\x27\x1c"):
            result.extend(seven_zip_clips(blob,url))
        else: result.append((url,blob))
    if not result: raise ValueError("No usable clips "+page)
    return result
def convert(report,source,blob,name,page,loop):
    with tempfile.TemporaryDirectory() as tmp:
        p=Path(tmp)/"input";p.write_bytes(blob);dst=Path(tmp)/"output.wav"
        rate=32000 if loop else 44100
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(p),"-t","90" if loop else "1.2","-af","highpass=f=35,alimiter=limit=0.9","-ac","2" if loop else "1","-ar",str(rate),"-c:a","pcm_s16le",str(dst)],check=True,timeout=40)
        with wave.open(str(dst)) as w:
            frames=w.getnframes();raw=w.readframes(frames)
            if frames<rate*(2 if loop else .05) or max(abs(int.from_bytes(raw[i:i+2],"little",signed=True)) for i in range(0,len(raw),2))<128: raise ValueError("Invalid/silent "+name)
        data=dst.read_bytes()
        (OUT/name).write_bytes(data)
        report[name]={"page":page,"source_file":source,"license":"CC0","sha256":hashlib.sha256(data).hexdigest(),"seconds":frames/rate,"sample_rate":rate}
def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    pages={"theme_industry":"steamboat-engine-sound","theme_hospital":"abandoned-passages-horror-ambience-loop","theme_lab":"lost-in-a-bad-place-horror-ambience-loop"}
    for name,slug in pages.items():
        page="https://opengameart.org/content/"+slug
        clips=samples(page)
        source,blob=max(clips,key=lambda x:len(x[1]))
        convert(report,source,blob,name+".wav",page,True)
    page="https://opengameart.org/content/metal-footsteps-on-concrete"
    clips=sorted(samples(page),key=lambda x:x[0])
    clips=list({hashlib.sha256(blob).hexdigest():(source,blob) for source,blob in clips}.values())
    if len(clips)<4: raise ValueError("Need four distinct concrete footsteps")
    for i,(source,blob) in enumerate(clips[:4]):
        convert(report,source,blob,f"metalstep_{i}.wav",page,False)
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.41 three ambient loops and four concrete footstep clips")
if __name__=="__main__": main()
