"""Reject clipped, empty, static or corrupt smoke frames before full rendering."""
import hashlib,sys
from pathlib import Path
from PIL import Image
ROOT=Path("art/infected_generated")
family=sys.argv[1]
prefix={"common":("idle","walk","attack","hit","death"),"runner":("runner_idle","run","runner_attack","runner_hit","runner_death"),"brute":("brute_idle","brute_walk","brute_attack","brute_hit","brute_death"),"limper":("limper_idle","limp","limper_attack","limper_hit","limper_death"),"dragger":("dragger_idle","drag","dragger_attack","dragger_hit","dragger_death"),"crawler":("crawl_idle","crawl","crawl_attack","crawl_hit","crawl_death")}[family]
for angle in range(0,48,12):
    for clip in prefix:
        files=sorted(ROOT.glob(f"infected_{angle:02d}_{clip}_[0-9][0-9].png"))
        assert len(files)==2,(family,angle,clip,len(files))
        signatures=set()
        for path in files:
            with Image.open(path) as image:
                image.verify()
            with Image.open(path) as image:
                im=image.convert("RGBA");assert im.size==(320,320)
                box=im.getchannel("A").getbbox()
                assert box and min(box[:2])>0 and max(box[2:])<320,(path.name,box)
                assert im.getchannel("A").getextrema()==(0,255)
                signatures.add(hashlib.sha256(im.tobytes()).hexdigest())
        assert len(signatures)==2,(family,clip,"static clip")
print("PASS imported family smoke",family)
