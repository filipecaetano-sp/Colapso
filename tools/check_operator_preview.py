"""Validate the real renders and publish a before/after sheet, not a subjective grade."""
import json
from pathlib import Path
from PIL import Image,ImageChops,ImageDraw
root=Path("build/operator-preview")
a=json.loads((root/"original.json").read_text())
b=json.loads((root/"revised.json").read_text())
assert a["anchor"]==b["anchor"] and a["size"]==b["size"]==256
assert len(a["poses"])==len(b["poses"])==64
sheet=Image.new("RGB",(8*180,16*190),(30,35,36))
d=ImageDraw.Draw(sheet)
changed=0
for i,(old,new) in enumerate(zip(a["poses"],b["poses"])):
    assert (old["direction"],old["clip"],old["phase"])==(new["direction"],new["clip"],new["phase"])
    imgs=[]
    for row in (old,new):
        with Image.open(root/row["path"]) as src:
            im=src.convert("RGBA")
        assert im.size==(256,256)
        box=im.getchannel("A").getbbox()
        assert box and box[0]>0 and box[1]>0 and box[2]<256 and box[3]<256,(row,box)
        assert len(row["muzzle"])==2
        imgs.append(im)
    diff=ImageChops.difference(imgs[0].convert("RGB"),imgs[1].convert("RGB"))
    changed+=int(diff.getbbox() is not None)
    col=i%8; direction=i//8
    for variant,im in enumerate(imgs):
        im.thumbnail((172,166))
        y=(direction*2+variant)*190
        x=col*180
        sheet.paste(im,(x+4,y+4),im)
        d.text((x+4,y+171),f"{'OLD' if variant==0 else 'NEW'} {old['clip']} {old['phase']:.2f}",fill=(230,230,230))
assert changed==64,changed
sheet.save(root/"before-after.png")
print("PASS 64 paired native previews, common anchors, uncropped actors and actual image differences")
