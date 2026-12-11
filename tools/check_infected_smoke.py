"""Early render gate: inspect representative actual PNGs before the full batch."""
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
expected={f"infected_{index:02d}_{clip}_{frame:02d}.png"
          for index in range(0,48,12)
          for clip,frame in (("idle",0),("walk",3),("run",3),("limp",3),("drag",3),("crawl",3),("attack",5),("death",5),("crawl_attack",5),("crawl_death",5))}
assert {p.name for p in ROOT.glob("*.png")}==expected,"Missing or unexpected smoke frames"
for name in sorted(expected):
    with Image.open(ROOT/name) as im:
        im.verify()
    with Image.open(ROOT/name) as im:
        assert im.size==(320,320),(name,im.size)
        alpha=im.convert("RGBA").getchannel("A")
        bounds=alpha.getbbox()
        assert bounds and min(bounds[:2])>0 and max(bounds[2:])<320,(name,"empty/clipped",bounds)
        assert alpha.getextrema()==(0,255),(name,"invalid alpha")
print("PASS isolated infected smoke PNGs: 40 frames, alpha, framing and CRC")
