"""Import curated CC0 audio during build; fail on missing samples, never synthesize substitutes."""
from pathlib import Path
from urllib.request import Request, urlopen
from urllib.parse import urljoin, urlparse, unquote
from html.parser import HTMLParser
import hashlib, io, json, re, subprocess, tempfile, wave, zipfile

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/audio/generated"
OUT.mkdir(parents=True,exist_ok=True)
REPORT={}
LIMIT=32*1024*1024
class Links(HTMLParser):
    def __init__(self):
        super().__init__(); self.links=[]
    def handle_starttag(self,tag,attrs):
        if tag=="a":
            self.links.append(dict(attrs).get("href",""))
def get(url):
    with urlopen(Request(url,headers={"User-Agent":"Colapso CC0 build/1.0"}),timeout=25) as response:
        blob=response.read(LIMIT+1)
    if len(blob)>LIMIT: raise ValueError("Download too large")
    return blob
def page_links(page):
    html=get(page).decode("utf-8","replace")
    if not re.search(r"creativecommons\.org/publicdomain/zero/1\.0",html,re.I) and not (urlparse(page).hostname == "kenney.nl" and re.search(r"CC0",html,re.I)):
        raise ValueError("CC0 license link not found: "+page)
    parser=Links(); parser.feed(html)
    return list(dict.fromkeys(urljoin(page,u) for u in parser.links if u))
def pack(page,match,direct=None):
    links=[u for u in page_links(page) if re.search(match,unquote(urlparse(u).path),re.I)]
    if not links and not direct: raise ValueError("Missing pack: "+page)
    url=links[0] if links else direct
    with zipfile.ZipFile(io.BytesIO(get(url))) as z:
        return [(i.filename,z.read(i)) for i in z.infolist() if i.file_size<=16*1024*1024 and not i.filename.startswith("__MACOSX") and i.filename.lower().endswith((".wav",".ogg",".mp3"))]
def file_sample(page,filename):
    links=[u for u in page_links(page) if Path(unquote(urlparse(u).path)).name.lower()==filename.lower()]
    if not links: raise ValueError("Missing file "+filename+"; available="+str([u for u in page_links(page) if re.search(r"\.(ogg|wav|mp3|zip)(?:$|\?)",u,re.I)]))
    return filename,get(links[0])
def pick(samples,pattern):
    matching=[(n,b) for n,b in samples if re.search(pattern,n,re.I)]
    if not matching: raise ValueError("Missing matching sample: "+pattern+"; available="+str([n for n,b in samples]))
    return sorted(matching,key=lambda x:x[0])[0]
def convert(sample,name,page,seconds,speed=1.0):
    source,blob=sample
    with tempfile.TemporaryDirectory() as temp:
        src=Path(temp)/"source"; src.write_bytes(blob)
        dst=Path(temp)/"output.wav"
        # Preserve more bandwidth for short combat recordings; long loops
        # retain the previous compact format to limit APK growth.
        rate=44100 if name.startswith(("pistol","smg","shotgun","rifle_alt","rifle_heavy","reload","dry_fire","explosion")) else 22050
        filters=f"aresample=44100,asetrate={round(44100*speed)},aresample={rate},highpass=f=40,alimiter=limit=0.85"
        subprocess.run(["ffmpeg","-v","error","-y","-i",str(src),"-t",str(seconds),"-af",filters,"-ac","1","-ar",str(rate),"-c:a","pcm_s16le",str(dst)],check=True,timeout=35)
        with wave.open(str(dst)) as w:
            frames=w.getnframes()
            raw=w.readframes(frames)
            if frames<100 or max(abs(int.from_bytes(raw[i:i+2],"little",signed=True)) for i in range(0,len(raw),2))<128:
                raise ValueError("Silent or empty clip: "+name)
        data=dst.read_bytes()
        (OUT/name).write_bytes(data)
        print("Imported",name,"from",source,flush=True)
        REPORT[name]={"page":page,"source_file":source,"license":"CC0","speed":speed,"sha256":hashlib.sha256(data).hexdigest(),"seconds":frames/rate,"sample_rate":rate}
shots="https://opengameart.org/content/gunshot-sounds"
samples=pack(shots,r"/sounds\.zip$")
pistol=pick(samples,r"(?:^|/)cz\.wav$|cz.?52|pistol")
convert(pistol,"pistol.wav",shots,1.3)
convert(pick(samples,r"shotty|shot.?gun|12.?gauge"),"shotgun.wav",shots,1.5)
# A pitched recording is a game approximation, not a recording of an SMG.
convert(pistol,"smg.wav",shots,1.0,1.15)
reload="https://opengameart.org/content/gun-reload-sound-effects"
convert(file_sample(reload,"clipload2.wav"),"reload.wav",reload,1.5)
zombies="https://opengameart.org/content/zombies-sound-pack"
z=sorted(pack(zombies,r"/zombies\.zip$"),key=lambda x:x[0])
if len(z)<4: raise ValueError("Need four zombie samples")
for i in range(4): convert(z[i],"zombie_%d.wav"%i,zombies,2.7)
# Keep the original 22-clip baseline assertion below. Extra clips are imported
# after that assertion, preserving the already verified audio contract.
# The author's OpenGameArt upload avoids Kenney's donation-modal HTML response.
steps="https://opengameart.org/content/50-rpg-sound-effects"
samples=pack(steps,r"/RPGsounds_Kenney\.zip$")
footsteps=sorted([(n,b) for n,b in samples if re.search(r"footstep",n,re.I)],key=lambda x:x[0])
if len(footsteps)<4: raise ValueError("Need four distinct steps: "+str([n for n,b in samples]))
for i in range(4):
    convert(footsteps[i],f"step_{i}.wav",steps,0.5)
wind="https://opengameart.org/content/wind-whoosh-loop"
wind_links=[u for u in page_links(wind) if re.search(r"\.(ogg|wav|mp3)$",unquote(urlparse(u).path),re.I) and "/sites/default/files/" in u]
if not wind_links: raise ValueError("Missing wind loop")
wind_url=wind_links[0]
convert((Path(unquote(urlparse(wind_url).path)).name,get(wind_url)),"wind.wav",wind,30.0)
# Recorded rainfall, metallic contact, and paper handling, all CC0.
rain="https://opengameart.org/content/amb-rain-loop-1"
convert(file_sample(rain,"amb_rain_loop_1.ogg"),"rain.wav",rain,90.0)
impact="https://opengameart.org/content/metal-impact-sounds"
convert(file_sample(impact,"thud2.wav"),"impact.wav",impact,0.8)
convert(file_sample(impact,"thud3.wav"),"collision.wav",impact,0.8)
paper="https://opengameart.org/content/scorchers-foley-sounds"
convert(file_sample(paper,"paper_rustling.wav"),"cash.wav",paper,0.65)
explosion="https://opengameart.org/content/mechanical-explosion"
convert(file_sample(explosion,"mechanical_explosion.wav"),"explosion.wav",explosion,3.0)
# CC0 recordings of airsoft handling by SpringySpringo; approximations for game reloads.
handling="https://opengameart.org/content/gun-reload-sounds"
convert(file_sample(handling,"assaultriflereload1_0.wav"),"reload_smg.wav",handling,1.65)
convert(file_sample(handling,"shotguncock_0.wav"),"reload_shotgun.wav",handling,2.0)
door="https://opengameart.org/content/door-open-sfx"
convert(file_sample(door,"door_open.wav"),"door_open.wav",door,1.5)
room="https://opengameart.org/content/loopable-dungeon-ambience"
convert(file_sample(room,"dungeon_ambient_1_0.ogg"),"indoor.wav",room,90.0)
assert len(REPORT)==22
assert len({v["sha256"] for v in REPORT.values()})==22
(OUT/"provenance.json").write_text(json.dumps(REPORT,indent=2),encoding="utf-8")
print("PASS 22 distinct CC0 sample-based sounds")
# Additional optional recordings. Do not replace working sounds if the source is unavailable.
click="https://opengameart.org/content/gun-reload-lock-or-click-sound"
try:
    convert(file_sample(click,"gun_reload_lock_or_click_sound.mp3"),"dry_fire.wav",click,0.5)
except Exception as exc:
    print("AUDIO FALLBACK dry_fire",str(exc),flush=True)
try:
    gun_samples=pack(shots,r"/sounds\.zip$")
    convert(pick(gun_samples,r"(?:^|/)sks[^/]*\.wav$"),"rifle_alt.wav",shots,1.2)
except Exception as exc:
    print("AUDIO FALLBACK rifle_alt",str(exc),flush=True)
(OUT/"provenance.json").write_text(json.dumps(REPORT,indent=2),encoding="utf-8")
# Reuse existing downloaded packs and actual distinct source members.
z_unique=[]
z_hashes=set()
for member,blob in z:
    digest=hashlib.sha256(blob).hexdigest()
    if digest not in z_hashes:
        z_unique.append((member,blob))
        z_hashes.add(digest)
if len(z_unique)<12:
    raise ValueError("Need twelve distinct infected recordings")
for i in range(4,12):
    convert(z_unique[i],f"zombie_{i}.wav",zombies,2.7)
# Additional rifle recording, not a claim that the fictional weapons are real.
gun_samples=pack(shots,r"/sounds\.zip$")
convert(pick(gun_samples,r"mosin|nagant"),"rifle_heavy.wav",shots,1.5)
convert(file_sample(reload,"clipload1.wav"),"reload_alt.wav",reload,1.5)
convert(file_sample(reload,"singlebullet1.wav"),"reload_single.wav",reload,1.5)
bang_page="https://opengameart.org/content/100-cc0-sfx"
bangs=pack(bang_page,r"100-CC0-SFX\.zip$")
convert(pick(bangs,r"explosion"),"explosion_alt.wav",bang_page,2.5)
required=[f"zombie_{i}.wav" for i in range(12)]+["rifle_heavy.wav","reload_alt.wav","reload_single.wav","explosion_alt.wav"]
if len({REPORT[k]["sha256"] for k in required})!=len(required):
    raise ValueError("Duplicate extended combat sounds")
(OUT/"provenance.json").write_text(json.dumps(REPORT,indent=2),encoding="utf-8")
print("PASS 0.47 twelve infected clips and four additional combat samples",flush=True)
print("Total audio clips:",len(REPORT),flush=True)

subprocess.run(["python3",str(ROOT/"tools/import_art.py")],check=True,timeout=420)
