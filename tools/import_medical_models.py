"""Render four original COLAPSO medical props; no downloads or external assets."""
from pathlib import Path
import hashlib,json,os,subprocess,tempfile
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
KINDS=("surgical_table","med_cart","lab_station","containment_pod")

def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    for kind in KINDS:
        with tempfile.TemporaryDirectory() as tmp:
            dst=Path(tmp)/"render.png"
            subprocess.run(["blender","-b","-t","4","--python-exit-code","1","--python",str(ROOT/"tools/render_prop.py"),"--","original:"+kind,str(dst)],check=True,timeout=240)
            with Image.open(dst) as rendered:
                img=rendered.convert("RGBA")
            alpha=img.getchannel("A")
            box=alpha.getbbox()
            if not box or alpha.getextrema()!=(0,255):
                raise ValueError("Missing transparent model silhouette "+kind)
            img=img.crop(box)
            if max(img.size)<512 or max(img.size)>1024:
                raise ValueError("Unexpected medical model resolution "+kind)
            out=OUT/f"render_{kind}.png"
            img.save(out,optimize=True)
            report[out.name]={"source":"Original COLAPSO geometry, tools/medical_models.py","license":"Original project art","author":"COLAPSO","transformation":"procedural PBR materials, beveled 3D geometry, orthographic Cycles render","width":img.width,"height":img.height,"sha256":hashlib.sha256(out.read_bytes()).hexdigest()}
            print("Rendered original medical model",kind,img.size,flush=True)
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.46 four original 3D medical and laboratory props",flush=True)
if __name__=="__main__": main()
