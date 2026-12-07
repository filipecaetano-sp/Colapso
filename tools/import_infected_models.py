"""Render seven original special infected bodies with a bounded texture budget."""
from pathlib import Path
import hashlib,json,subprocess,tempfile
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
KINDS=("brute","spitter","charger","shielded","bloater","regenerator","frostguard")
def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    for kind in KINDS:
        with tempfile.TemporaryDirectory() as tmp:
            dst=Path(tmp)/"render.png"
            subprocess.run(["blender","-b","-t","4","--python-exit-code","1","--python",str(ROOT/"tools/render_prop.py"),"--","infected:"+kind,str(dst)],check=True,timeout=240)
            with Image.open(dst) as source:
                img=source.convert("RGBA")
            alpha=img.getchannel("A")
            if not alpha.getbbox() or alpha.getextrema()!=(0,255):
                raise ValueError("Invalid infected silhouette "+kind)
            # Retain a square canvas and common pivot so shoulders and attack
            # layers do not drift when a different body texture is selected.
            if img.size!=(512,512):
                raise ValueError("Unexpected infected canvas size")
            path=OUT/f"infected_body_{kind}.png"
            img.save(path,optimize=True)
            report[path.name]={"source":"Original COLAPSO geometry, tools/infected_models.py","license":"Original project art","author":"COLAPSO","transformation":"orthographic +X-forward upper-body render, shared pivot","width":512,"height":512,"sha256":hashlib.sha256(path.read_bytes()).hexdigest()}
            print("Rendered special infected",kind,flush=True)
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.47 seven original special infected body renders",flush=True)
if __name__=="__main__": main()
