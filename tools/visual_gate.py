"""Compare scene content, not merely version labels or file sizes."""
import argparse,json
from pathlib import Path
from PIL import Image,ImageChops
def composite(root):
    m=json.loads((root/"reception.json").read_text())
    image=Image.open(root/"reception.png").convert("RGBA")
    for prop in sorted(m["objects"],key=lambda p:p["anchor"][1]):
        texture=Image.open(root/Path(prop["path"]).name).convert("RGBA")
        image.alpha_composite(texture,tuple(prop["crop_origin"]))
    return image.convert("RGB")
def compare(a,b,threshold,min_fraction):
    assert a.size==b.size, (a.size,b.size)
    diff=ImageChops.difference(a.convert("RGB"),b.convert("RGB"))
    # Any channel difference >= threshold counts; avoids noise-only changes.
    channels=diff.split()
    maximum=ImageChops.lighter(ImageChops.lighter(channels[0],channels[1]),channels[2])
    h=maximum.histogram()
    fraction=sum(h[threshold:])/(a.width*a.height)
    print(f"Visual change: {fraction:.2%} of pixels (threshold {threshold})")
    assert fraction>=min_fraction, "Insufficient visible change"
    return fraction
if __name__=="__main__":
    import sys
    if sys.argv[1]=="--screenshots":
        a,b=[Image.open(p).convert("RGB") for p in sys.argv[2:4]]
        assert a.size==b.size
        # Exclude HUD and stick regions: verify central actual environment.
        w,h=a.size
        box=(int(w*.18),int(h*.24),int(w*.82),int(h*.78))
        compare(a.crop(box),b.crop(box),16,.035)
        print("PASS Android scene visibly changed")
    else:
        before,after,out=map(Path,sys.argv[1:4])
        a,b=composite(before),composite(after)
        fraction=compare(a,b,18,.08)
        out.mkdir(parents=True,exist_ok=True)
        a.save(out/"before.png"); b.save(out/"after.png")
        panel=Image.new("RGB",(a.width*2,a.height))
        panel.paste(a,(0,0));panel.paste(b,(a.width,0))
        panel.save(out/"before-after.png")
        (out/"metrics.json").write_text(json.dumps({"changed_pixel_fraction":fraction,"threshold":18},indent=2))
        print("PASS rendered scenario visually changed")
