"""Prepare licensed recorded gunshots at build time, not synthesized replacements."""
import hashlib,json,re,subprocess,tempfile,wave,zipfile,array,io
from pathlib import Path
from urllib.request import urlopen,Request
SOURCE="https://lpc.opengameart.org/sites/default/files/sounds.zip"
PAGE="https://lpc.opengameart.org/comment/60382"
MIRROR="https://opengameart.org/sites/default/files/sounds.zip"
OUT=Path("art/weapon_audio_generated")
CATEGORIES={"pistol":r"^cz$|cz[ _-]*52|pistol|handgun","shot":r"sks|mosin|nagant|rifle","shotgun":r"^shotty$|shot[ _-]*gun|12[ _-]*ga"}
RATE=44100

def download():
    for url in (SOURCE,MIRROR):
        try:
            with urlopen(Request(url,headers={"User-Agent":"COLAPSO asset build/1.0"}),timeout=30) as r:
                data=r.read(24*1024*1024+1)
            if len(data)>24*1024*1024 or not data.startswith(b"PK"):raise ValueError("Not a bounded ZIP")
            return data,url
        except Exception as exc:print("Asset mirror failed",url,exc,flush=True)
    raise RuntimeError("Recorded gunshot source unavailable")

def classify(name):
    basename=Path(name).stem.lower()
    for key in ("shotgun","pistol","shot"):
        if re.search(CATEGORIES[key],basename):return key
    return None

def write_variants(samples,output,key):
    if not samples:raise ValueError("Empty recording")
    peak=max(abs(v) for v in samples)
    if peak<1000:raise ValueError("Recording is too quiet")
    block=220
    levels=[max(abs(v) for v in samples[i:i+block]) for i in range(0,len(samples),block)]
    candidates=sorted(range(len(levels)),key=lambda i:levels[i],reverse=True)
    peaks=[]
    for idx in candidates:
        if levels[idx]<peak*.52:break
        if all(abs(idx-other)>RATE*.60/block for other in peaks):peaks.append(idx)
        if len(peaks)==3:break
    result=[]
    for idx in sorted(peaks):
        start=max(0,idx*block-int(RATE*.035));stop=min(len(samples),start+int(RATE*.80))
        clip=samples[start:stop]
        if len(clip)<RATE*.07:continue
        maximum=max(abs(v) for v in clip)
        gain=min(2.0,25000/max(1,maximum))
        out=array.array("h")
        for i,v in enumerate(clip):
            fade=min(1.,i/120,(len(clip)-1-i)/max(1,int(RATE*.055)))
            out.append(round(max(-32767,min(32767,v*gain*fade))))
        path=output/f"{key}_{len(result)}.wav"
        with wave.open(str(path),"wb") as f:
            f.setnchannels(1);f.setsampwidth(2);f.setframerate(RATE);f.writeframes(out.tobytes())
        result.append({"file":path.name,"sha256":hashlib.sha256(path.read_bytes()).hexdigest(),"duration":len(out)/RATE})
    if not result:raise ValueError("No valid recorded transients")
    return result

def prepare(data,url):
    OUT.mkdir(parents=True,exist_ok=True)
    report={"source":PAGE,"download":url,"author":"Tabasco","license":"CC0-1.0","archive_sha256":hashlib.sha256(data).hexdigest(),"recordings":{}}
    with zipfile.ZipFile(io.BytesIO(data)) as z, tempfile.TemporaryDirectory() as tmp:
        assert z.testzip() is None
        groups={key:[] for key in CATEGORIES}
        for info in z.infolist():
            if info.file_size>20*1024*1024 or info.is_dir():continue
            if Path(info.filename).suffix.lower() not in (".wav",".mp3",".ogg",".flac",".wma",".aiff"):continue
            key=classify(info.filename)
            if key:groups[key].append(info)
        assert all(groups.values()),("Unrecognized archive recordings",z.namelist())
        for key,files in groups.items():
            info=max(files,key=lambda a:a.file_size)
            source=Path(tmp)/("recording"+Path(info.filename).suffix)
            source.write_bytes(z.read(info))
            pcm=subprocess.check_output(["ffmpeg","-v","error","-i",str(source),"-t","90","-ac","1","-ar",str(RATE),"-f","s16le","-"],timeout=60)
            samples=array.array("h");samples.frombytes(pcm)
            report["recordings"][key]={"member":info.filename,"variants":write_variants(samples,OUT,key)}
    (OUT/"provenance.json").write_text(json.dumps(report,indent=2))
    print("PASS licensed recorded gunshots",json.dumps(report),flush=True)

if __name__=="__main__":
    data,url=download();prepare(data,url)
