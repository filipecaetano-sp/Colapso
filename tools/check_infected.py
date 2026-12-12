"""Fail on clipped, repeated, missing or misregistered animation cells."""
import hashlib,json,math
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
m=json.loads((ROOT/"infected.json").read_text())
assert m["schema"]==2 and m["actor"]=="quarantine_infected_v4" and set(m["families"])=={"common","runner","brute","limper","dragger","crawler"} and m["size"]==320
expected_clips={"idle":4,"walk":10,"run":10,"limp":10,"drag":10,"crawl":10,"attack":6,"hit":3,"death":6,"crawl_idle":4,"crawl_attack":6,"crawl_hit":3,"crawl_death":6,"brute_idle":4,"brute_walk":10,"brute_attack":6,"brute_hit":3,"brute_death":6}
for family in ("runner","limper","dragger"):
    for action in ("idle","attack","hit","death"):
        expected_clips[family+"_"+action]=expected_clips[action]
assert m["clips"]==expected_clips
assert len(m["directions"])==48
x,y=m["crop"]["origin"]
w,h=m["crop"]["size"]
assert 0<=x and 0<=y and 0<w<=320-x and 0<h<=320-y
assert all(0<=v<=320 for v in m["anchor"])
assert abs(m["scale"]-(1600/15.8)/(320/3.45))<.00001
angles=sorted(d["angle"]%(2*math.pi) for d in m["directions"])
assert all(abs(b-a-2*math.pi/48)<.002 for a,b in zip(angles,angles[1:]+[angles[0]+2*math.pi]))
paths=set()
idle_signatures=set()
for d in m["directions"]:
    assert set(d["clips"])==set(m["clips"])
    for clip,path in d["clips"].items():
        file=ROOT/Path(path).name
        assert path=="res://art/infected_generated/"+file.name
        assert file not in paths
        paths.add(file)
        with Image.open(file) as im:
            im.verify()
        with Image.open(file) as im:
            im=im.convert("RGBA")
            count=m["clips"][clip]
            assert im.size==(w*count,h)
            signatures=set()
            for i in range(count):
                cell=im.crop((i*w,0,(i+1)*w,h))
                alpha=cell.getchannel("A")
                assert alpha.getbbox() and alpha.getextrema()==(0,255)
                signatures.add(hashlib.sha256(cell.tobytes()).digest())
            assert len(signatures)>=2,(file,"static clip")
            if clip=="idle":
                idle_signatures.update(signatures)
assert len(paths)==1440 and len(idle_signatures)>=48
report={"directions":48,"frames":8352,"atlases":1440,"rgba8_bytes":sum(w*h*m["clips"][c]*4 for d in m["directions"] for c in d["clips"]),
        "png_bytes":sum((ROOT/Path(p).name).stat().st_size for p in paths)}
(ROOT/"infected_memory_report.json").write_text(json.dumps(report,indent=2))
# Reviewable contact sheet, outside the game export.
# Six columns of gait types and twelve evenly spaced directions.
gaits=("idle","walk","run","brute_walk","limp","drag","crawl")
preview=Image.new("RGB",(len(gaits)*200,12*200),(38,45,43))
for row,d in enumerate(m["directions"][::4]):
    hashes=set()
    for col,clip in enumerate(gaits):
        with Image.open(ROOT/Path(d["clips"][clip]).name) as im:
            frame=im.convert("RGBA").crop((3*w,0,4*w,h))
            hashes.add(hashlib.sha256(frame.tobytes()).digest())
            frame.thumbnail((190,190),Image.Resampling.LANCZOS)
            preview.paste(frame,(col*200+(200-frame.width)//2,row*200+(200-frame.height)//2),frame)
    assert len(hashes)==len(gaits),("duplicate gait pose",row)
# Each family must be distinct even when stationary.
for direction in m["directions"][::12]:
    signatures=set()
    for clip in ("idle","runner_idle","brute_idle","limper_idle","dragger_idle","crawl_idle"):
        with Image.open(ROOT/Path(direction["clips"][clip]).name) as im:
            signatures.add(hashlib.sha256(im.convert("RGBA").crop((0,0,w,h)).tobytes()).digest())
    assert len(signatures)==6,"Enemy families share the same stationary image"
Path("build").mkdir(exist_ok=True)
preview.save("build/infected-preview.png")
# Looping contact sheet with consistent cell placement and unchanged source atlases.
animated=[]
for frame in range(10):
    panel=Image.new("RGB",(len(gaits)*200,2*200),(38,45,43))
    for row,d in enumerate((m["directions"][0],m["directions"][18])):
        for col,clip in enumerate(gaits):
            with Image.open(ROOT/Path(d["clips"][clip]).name) as im:
                idx=frame*m["clips"][clip]//10
                cell=im.convert("RGBA").crop((idx*w,0,(idx+1)*w,h))
                # Do not trim individual frames; preserve the common anchor.
                cell.thumbnail((190,190),Image.Resampling.LANCZOS)
                panel.paste(cell,(col*200+(200-cell.width)//2,row*200+(200-cell.height)//2),cell)
    animated.append(panel)
animated[0].save("build/infected-motion.gif",save_all=True,append_images=animated[1:],duration=100,loop=0,disposal=2)
print("PASS infected asset integrity, animation diversity, directional projection and memory report")
