"""Validate independent room, spawn clearance and composited art proof."""
import json
from pathlib import Path
from PIL import Image, ImageChops
import sys
room=sys.argv[1]
assert room in ("ward","laboratory")
root=Path("art")/(room+"_generated")
m=json.loads((root/(room+".json")).read_text())
assert m["schema"]==1 and m["room_id"]==room and m["size"]==[1600,1040]
assert m["visual_revision"]==room+"_original_v1"
assert len(m["objects"])==20 and len({e["id"] for e in m["objects"]})==20
backdrop=root/(room+".png")
with Image.open(backdrop) as source:
    assert source.size==(1600,1040)
    source.verify()
with Image.open(backdrop) as source:
    preview=source.convert("RGBA")
assert preview.getchannel("A").getextrema()==(255,255)
sx,sy=m["spawn"]
assert 0<sx<1600 and 0<sy<1040
for obj in sorted(m["objects"],key=lambda e:e["anchor"][1]):
    xs,ys=zip(*obj["polygon"])
    assert max(xs)>min(xs) and max(ys)>min(ys)
    assert not(min(xs)-20<sx<max(xs)+20 and min(ys)-20<sy<max(ys)+20),obj["name"]
    name=Path(obj["path"]).name
    assert obj["path"]=="res://art/"+room+"_generated/"+name
    with Image.open(root/name) as image:
        image.verify()
    with Image.open(root/name) as source:
        im=source.convert("RGBA")
        assert list(im.size)==obj["image_size"]
        assert im.getchannel("A").getbbox() is not None
        x,y=obj["crop_origin"]
        assert 0<=x and 0<=y and x+im.width<=1600 and y+im.height<=1040
        preview.alpha_composite(im,(x,y))
with Image.open("art/generated/reception.png") as reception:
    assert ImageChops.difference(preview.convert("RGB"),reception.convert("RGB")).getbbox()
Path("build").mkdir(exist_ok=True)
assert any(o["name"]=="Sealed service door" for o in m["objects"])
if room=="ward":
    assert sum(o["name"].startswith("Ward bed ") for o in m["objects"])==4
    assert any(o["name"]=="Medical supply trolley" and o["kind"]=="movable" for o in m["objects"])
else:
    assert sum(o["name"].startswith("Research workstation ") for o in m["objects"])==4
    assert sum(o["name"]=="Evidence terminal" for o in m["objects"])==1

preview.save("build/"+room+"-preview.png")
print("PASS distinct",room,"art, 20 props, manifest, alpha and spawn clearance")
