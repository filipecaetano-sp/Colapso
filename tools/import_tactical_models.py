"""Render original character equipment; independent of the environmental model count."""
from pathlib import Path
import hashlib,json,subprocess,tempfile
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
KINDS=("class_assault","class_medic","class_heavy","vest","helmet","boots")

def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    for kind in KINDS:
        with tempfile.TemporaryDirectory() as tmp:
            dst=Path(tmp)/"render.png"
            subprocess.run(["blender","-b","-t","4","--python-exit-code","1","--python",str(ROOT/"tools/render_prop.py"),"--","gear:"+kind,str(dst)],check=True,timeout=240)
            with Image.open(dst) as source:
                img=source.convert("RGBA")
            bounds=img.getchannel("A").getbbox()
            if not bounds or img.getchannel("A").getextrema()!=(0,255):
                raise ValueError("Invalid tactical silhouette "+kind)
            img=img.crop(bounds)
            img.thumbnail((512,512),Image.Resampling.LANCZOS)
            if max(img.size)<256:
                raise ValueError("Insufficient tactical detail "+kind)
            out=OUT/f"gear_{kind}.png"
            img.save(out,optimize=True)
            report[out.name]={"source":"Original COLAPSO geometry, tools/tactical_models.py","license":"Original project art","author":"COLAPSO","transformation":"orthographic +X-forward render with procedural PBR","width":img.width,"height":img.height,"sha256":hashlib.sha256(out.read_bytes()).hexdigest()}
            print("Rendered tactical gear",kind,img.size,flush=True)
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS six original tactical equipment renders",flush=True)
if __name__=="__main__": main()
