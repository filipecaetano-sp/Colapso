"""Validate original 3D renders and replace furniture only in production rooms."""
import argparse, hashlib, json, math, sys
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw
try:
    from .environment_foundry import ROOMS, directory, resource, rect, geometry_digest, composite, changed_fraction, W, H
except ImportError:
    from environment_foundry import ROOMS, directory, resource, rect, geometry_digest, composite, changed_fraction, W, H
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from environment_model_catalog import FAMILIES, PIXELS_PER_METRE, SIZE, VARIANTS, REVISION, family_for

LIB=Path("build/prop-model-library")

def validate_library():
    data=json.loads((LIB/"models.json").read_text())
    assert data["revision"]==REVISION
    records={(e["family"],e["variant"]):e for e in data["models"]}
    assert len(data["models"])==len(records)==len(FAMILIES)*VARIANTS
    for family,dims in FAMILIES.items():
        fingerprints=set()
        for v in range(VARIANTS):
            e=records[family,v]
            assert e["footprint"]==list(dims) and e["parts"]>=8
            assert e["file"]==f"{family}_{v}.png"
            assert all(abs(p-SIZE/2)<.01 for p in e["origin"])
            with Image.open(LIB/e["file"]) as im:
                assert im.size==(SIZE,SIZE) and im.mode=="RGBA"
                box=im.getchannel("A").getbbox()
                assert box and min(box[:2])>0 and max(box[2:])<SIZE
                assert box[2]-box[0]>20 and box[3]-box[1]>20
                fingerprints.add(hashlib.sha256(im.tobytes()).hexdigest())
        assert len(fingerprints)==VARIANTS,family
    return records

def fit_model(image,record,footprint):
    """Native ground projection is preserved when fitting to the existing bounds."""
    w,d=record["footprint"]
    xscale=footprint[0]/(w*PIXELS_PER_METRE)
    yscale=footprint[1]/(d*PIXELS_PER_METRE*(22/math.hypot(8,22)))
    assert .40<xscale<1.8 and .40<yscale<1.8,(record["family"],xscale,yscale)
    alpha=image.getchannel("A").getbbox()
    assert alpha
    x0,y0,x1,y1=alpha
    box=(max(0,x0-2),max(0,y0-2),min(SIZE,x1+2),min(SIZE,y1+2))
    crop=image.crop(box)
    size=(max(1,round(crop.width*xscale)),max(1,round(crop.height*yscale)))
    fitted=crop.resize(size,Image.Resampling.LANCZOS)
    offset=[round((box[0]-record["origin"][0])*xscale,3),round((box[1]-record["origin"][1])*yscale,3)]
    return fitted,offset

def verify_room(m):
    assert m["model_revision"]==REVISION
    report=m["model_report"]
    assert report["geometry_sha256"]==geometry_digest(m)
    selected=[o for o in m["objects"] if family_for(o["name"])]
    assert len(selected)==report["replaced"] and len(selected)>=8
    for o in selected:
        assert o["model_family"]==family_for(o["name"]) and 0<=o["model_variant"]<VARIANTS
        assert o["path"].split("/")[-1].startswith("mesh_")
        with Image.open(resource(o["path"])) as im:
            assert im.size==tuple(o["image_size"]) and im.getchannel("A").getbbox()
    return report

def render_floor(m):
    floor=Image.new("RGBA",(W,H))
    for chunk in m["chunks"]:
        x,y,w,h=chunk["rect"]
        with Image.open(resource(chunk["path"])) as tile:
            floor.paste(tile.convert("RGBA"),(x,y))
    return floor

def apply_room(room,records):
    out=directory(room)
    path=out/(room+".json")
    m=json.loads(path.read_text())
    assert m["environment_revision"]=="environment_foundry_v1"
    assert not m.get("model_revision")
    digest=geometry_digest(m)
    assert digest==m["environment_report"]["geometry_sha256"]
    floor=render_floor(m)
    before=composite(floor,m)
    count=0;used=set();cached={};families=set()
    for o in m["objects"]:
        family=family_for(o["name"])
        if not family:continue
        x0,y0,x1,y1=rect(o)
        width,height=round(x1-x0,3),round(y1-y0,3)
        variant=count%VARIANTS
        key=(family,variant,width,height)
        if key not in cached:
            record=records[family,variant]
            with Image.open(LIB/record["file"]) as im:
                sprite,offset=fit_model(im.convert("RGBA"),record,(width,height))
            filename="mesh_"+family+"_"+hashlib.sha256(repr(key).encode()).hexdigest()[:12]+".png"
            sprite.save(out/filename,compress_level=6)
            cached[key]=("res://"+(out/filename).as_posix(),list(sprite.size),offset)
        sprite_path,size,offset=cached[key]
        o["model_base_path"]=o["path"]
        o["model_family"]=family
        o["model_variant"]=variant
        o["path"]=sprite_path
        o["image_size"]=size
        o["crop_origin"]=[round(o["anchor"][0]+offset[0],3),round(o["anchor"][1]+offset[1],3)]
        used.add(sprite_path);families.add(family);count+=1
    assert geometry_digest(m)==digest,"Collisions, routes or physics changed"
    assert count>=8,(room,count)
    after=composite(floor,m)
    delta=changed_fraction(before,after,12)
    assert delta>.001,(room,delta)
    m["model_revision"]=REVISION
    m["model_report"]={"geometry_sha256":digest,"replaced":count,"families":sorted(families),
                       "unique_sprites":len(used),"changed_fraction":delta}
    path.write_text(json.dumps(m,indent=2))
    verify_room(m)
    # Remove the intermediate graded sprites only when no production prop uses them.
    live={o["path"] for o in m["objects"]}
    for old in out.glob("env_*.png"):
        if "res://"+old.as_posix() not in live:old.unlink()
    preview=after.copy();preview.thumbnail((1800,1170),Image.Resampling.LANCZOS)
    preview.convert("RGB").save(f"build/{room}-models-preview.png")
    # Show the most changed nearby area, not an empty map center.
    candidates=[]
    for x in range(640,W-639,480):
        for y in range(360,H-359,360):
            box=(x-640,y-360,x+640,y+360)
            candidates.append((changed_fraction(before.crop(box),after.crop(box),12),box))
    _,box=max(candidates)
    panel=Image.new("RGB",(2560,720))
    panel.paste(before.crop(box).convert("RGB"),(0,0));panel.paste(after.crop(box).convert("RGB"),(1280,0))
    panel.save(f"build/{room}-models-comparison.png")
    if room=="reception":
        after.convert("RGB").save("build/reception-large-composite.png")
        preview.save("build/reception-large-preview.png")
        x,y=m["spawn"];x=min(W-640,max(640,x));y=min(H-360,max(360,y))
        box=(x-640,y-360,x+640,y+360)
        with Image.open("build/reception-opening-comparison.png") as old:prior=old.convert("RGB")
        prior.paste(after.crop(box).convert("RGB"),(1280,0))
        prior.save("build/reception-opening-comparison.png")
    else:
        preview.save("build/"+room+("-large-preview.png" if room=="ward" else "-macro-preview.png"))
    print("PASS replaced original furniture geometry",room,m["model_report"],flush=True)
    return m["model_report"]

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("--validate-library",action="store_true")
    args=parser.parse_args()
    records=validate_library()
    if args.validate_library:
        print("PASS 45 original 3D model renders, framing and distinct variants")
        return
    report={room:apply_room(room,records) for room in ROOMS}
    (Path("build")/"prop-model-report.json").write_text(json.dumps(report,indent=2))
    sheet=Image.new("RGB",(3*320,len(FAMILIES)*200),(53,59,59));draw=ImageDraw.Draw(sheet)
    for row,family in enumerate(FAMILIES):
        for v in range(VARIANTS):
            with Image.open(LIB/records[family,v]["file"]) as source:
                im=source.convert("RGBA");im=im.crop(im.getchannel("A").getbbox())
                im.thumbnail((296,165),Image.Resampling.LANCZOS)
                sheet.paste(im,(v*320+(320-im.width)//2,row*200+8),im)
            draw.text((v*320+160,row*200+184),f"{family}  /  {v+1}",fill=(235,233,220),anchor="mm")
    sheet.save("build/prop-model-library.png")
    print("PASS seven sectors use replacement geometry with immutable navigation")

if __name__=="__main__":main()
