"""Fail on clipped, repeated, missing or misregistered animation cells."""
import hashlib,json,math
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
m=json.loads((ROOT/"infected.json").read_text())
assert m["schema"]==1 and m["actor"]=="orderly" and m["size"]==320
assert m["clips"]=={"idle":4,"walk":8,"attack":6,"hit":3,"death":6}
assert len(m["directions"])==16
x,y=m["crop"]["origin"]
w,h=m["crop"]["size"]
assert 0<=x and 0<=y and 0<w<=320-x and 0<h<=320-y
assert all(0<=v<=320 for v in m["anchor"])
assert abs(m["scale"]-(1600/15.8)/(320/3.45))<.00001
angles=sorted(d["angle"]%(2*math.pi) for d in m["directions"])
assert all(abs(b-a-2*math.pi/16)<.002 for a,b in zip(angles,angles[1:]+[angles[0]+2*math.pi]))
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
assert len(paths)==80 and len(idle_signatures)>=16
report={"directions":16,"frames":432,"atlases":80,"rgba8_bytes":sum(w*h*m["clips"][c]*4 for d in m["directions"] for c in d["clips"]),
        "png_bytes":sum(p.stat().st_size for p in paths)}
(ROOT/"infected_memory_report.json").write_text(json.dumps(report,indent=2))
# Reviewable contact sheet, outside the game export.
preview=Image.new("RGB",(4*200,4*200),(38,45,43))
for i,d in enumerate(m["directions"]):
    with Image.open(ROOT/Path(d["clips"]["walk"]).name) as im:
        frame=im.convert("RGBA").crop((0,0,w,h))
        frame.thumbnail((190,190),Image.Resampling.LANCZOS)
        preview.paste(frame,((i%4)*200+(200-frame.width)//2,(i//4)*200+(200-frame.height)//2),frame)
Path("build").mkdir(exist_ok=True)
preview.save("build/infected-preview.png")
print("PASS infected asset integrity, animation diversity, directional projection and memory report")
