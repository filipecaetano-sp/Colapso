"""Validate two distinct representative rendered frames per clip before full batch."""
import hashlib
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
CLIPS={"idle":4,"walk":10,"run":10,"limp":10,"drag":10,"crawl":10,
       "attack":6,"hit":3,"death":6,"crawl_idle":4,"crawl_attack":6,"crawl_hit":3,"crawl_death":6,
       "brute_idle":4,"brute_walk":10,"brute_attack":6,"brute_hit":3,"brute_death":6}
for family in ("runner","limper","dragger"):
    for action in ("idle","attack","hit","death"):
        CLIPS[family+"_"+action]=CLIPS[action]
LOOPS={"idle","walk","run","limp","drag","crawl","crawl_idle","brute_idle","brute_walk","runner_idle","limper_idle","dragger_idle"}
expected=set()
for index in range(0,48,12):
    for clip,count in CLIPS.items():
        signatures=set()
        second=max(1,count//4) if clip in LOOPS else count//2
        for frame in (0,second):
            name=f"infected_{index:02d}_{clip}_{frame:02d}.png"
            expected.add(name)
            with Image.open(ROOT/name) as im:
                im.verify()
            with Image.open(ROOT/name) as im:
                assert im.size==(320,320),(name,im.size)
                rgba=im.convert("RGBA")
                alpha=rgba.getchannel("A")
                bounds=alpha.getbbox()
                assert bounds and min(bounds[:2])>0 and max(bounds[2:])<320,(name,"empty/clipped",bounds)
                assert alpha.getextrema()==(0,255),(name,"invalid alpha")
                signatures.add(hashlib.sha256(rgba.tobytes()).digest())
        assert len(signatures)==2,(index,clip,"static sampled poses")
assert {p.name for p in ROOT.glob("*.png")}==expected and len(expected)==240
print("PASS isolated infected smoke PNGs: 240 frames, alpha, framing, CRC and distinct poses")
