"""Build actual reduced-resolution GPU resources, not runtime scale tricks."""
from pathlib import Path
import hashlib,json
from PIL import Image
ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/"assets/art/generated"
def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    groups=[("photo_",7,512,1024),("render_",19,384,512),("room_art_",4,900,1800)]
    count=0
    for prefix,expected,low,medium in groups:
        sources=sorted(p for p in OUT.glob(prefix+"*.png") if not p.stem.endswith(("_low","_medium")))
        if len(sources)!=expected:
            raise ValueError(f"{prefix}: expected {expected}, found {len(sources)}")
        for source in sources:
            with Image.open(source) as original:
                for suffix,limit in (("low",low),("medium",medium)):
                    img=original.copy()
                    img.thumbnail((limit,limit),Image.Resampling.LANCZOS)
                    dst=OUT/(source.stem+"_"+suffix+".png")
                    img.save(dst,optimize=True)
                    report[dst.name]={**report[source.name],"derived_from":source.name,"transformation":"Lanczos downsample of verified master","width":img.width,"height":img.height,"sha256":hashlib.sha256(dst.read_bytes()).hexdigest()}
                    count+=1
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print(f"PASS 0.47 {count} reduced-resolution graphics assets",flush=True)
if __name__=="__main__": main()
