"""Compare scene content, not merely version labels or file sizes."""
import argparse,json,math,os
from pathlib import Path
from PIL import Image,ImageChops
def composite(root):
    if root.is_file():
        return Image.open(root).convert("RGB")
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
def project_reference(reference,meta,size):
    # Godot canvas maps world to logical viewport, while readback may be scaled.
    # Inverse affine maps each output pixel back to the authored world image.
    a,b,c,d,tx,ty=map(float,meta["canvas"])
    lw,lh=map(float,meta["viewport"])
    w,h=size
    assert all(math.isfinite(q) for q in [a,b,c,d,tx,ty,lw,lh])
    assert lw>0 and lh>0 and w>0 and h>0
    det=a*d-b*c
    assert abs(det)>1e-6
    coeff=(d/det*lw/w,-c/det*lh/h,(c*ty-d*tx)/det,
           -b/det*lw/w,a/det*lh/h,(b*tx-a*ty)/det)
    return reference.transform(size,Image.Transform.AFFINE,coeff,Image.Resampling.BILINEAR)

def verify_runtime(before,after,actual,meta,expected_request,expected_version,expected_revision,expected_directions):
    assert meta["request"]==expected_request,"Stale capture request"
    assert meta["version"]==expected_version, f"Frame version {meta['version']} != expected {expected_version}"
    assert meta["revision"]==expected_revision, "Unexpected scene revision"
    assert meta["directions"]==expected_directions, "Unexpected direction count"
    assert meta["props"]>=20 and list(actual.size)==meta["image"]
    w,h=actual.size
    assert w>=640 and h>=360
    assert w>h and meta["viewport"][0]>meta["viewport"][1], "Android frame must be landscape"
    old=project_reference(before,meta,actual.size)
    new=project_reference(after,meta,actual.size)
    # Exclude HUD, sticks, edges and character. Compare only changed world pixels,
    # not version text or file hashes. Robust to some sprite occlusion and filtering.
    box=(int(w*.16),int(h*.22),int(w*.84),int(h*.77))
    old=old.crop(box).resize((320,180),Image.Resampling.BILINEAR)
    new=new.crop(box).resize((320,180),Image.Resampling.BILINEAR)
    actual=actual.crop(box).resize((320,180),Image.Resampling.BILINEAR)
    changed=closer=0
    new_error=old_error=0
    for p,q,r in zip(old.getdata(),new.getdata(),actual.getdata()):
        if max(abs(x-y) for x,y in zip(p,q))<20: continue
        changed+=1
        dn=sum(abs(x-y) for x,y in zip(q,r))/3
        do=sum(abs(x-y) for x,y in zip(p,r))/3
        new_error+=dn;old_error+=do
        closer+=int(dn+3<do)
    assert changed>=1500,"Insufficient changed scenery visible in this viewport"
    fraction=closer/changed
    new_mean=new_error/changed
    old_mean=old_error/changed
    print(f"Runtime: {changed} changed samples; {fraction:.2%} closer to new; new MAE={new_mean:.2f}; old MAE={old_mean:.2f}")
    assert fraction>=.60 and new_mean<old_mean*.88 and new_mean<48,"Rendered game does not match new scenery"
    return {"changed_samples":changed,"closer_to_new_fraction":fraction,"new_mean_error":new_mean,"old_mean_error":old_mean}

if __name__=="__main__":
    import sys
    if sys.argv[1]=="--runtime":
        from build_config import read_config
        old,new,frame,meta,manifest=map(Path,sys.argv[2:7])
        config=read_config()
        scene=json.loads(manifest.read_text())
        report=verify_runtime(Image.open(old).convert("RGB"),Image.open(new).convert("RGB"),Image.open(frame).convert("RGB"),json.loads(meta.read_text()),os.environ["GITHUB_RUN_ID"]+"-"+os.environ.get("GITHUB_RUN_ATTEMPT","1"),config["COLAPSO_VERSION"],scene["visual_revision"],len(scene["operator"]["directions"]))
        (frame.parent/"runtime-visual-metrics.json").write_text(json.dumps(report,indent=2))
        print("PASS actual Godot Android framebuffer matches new scene")
    elif sys.argv[1]=="--screenshots":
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
