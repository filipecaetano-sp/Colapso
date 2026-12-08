"""Compute guarded alpha bounds without modifying source atlas pixels."""
from pathlib import Path
from PIL import Image
import hashlib
import json

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "assets/art/directional_bounds.json"
SOURCES = {
    "predator": ROOT / "assets/art/predador02/predador.png",
    "primordial": ROOT / "assets/art/primordial01/primordial.png",
}
CELL = 128
GUARD = 2

def measure(image):
    if image.size != (22*CELL, 8*CELL):
        raise ValueError("Unexpected directional atlas dimensions")
    alpha = image.convert("RGBA").getchannel("A")
    result = []
    for row in range(8):
        for col in range(22):
            cell = alpha.crop((col*CELL,row*CELL,(col+1)*CELL,(row+1)*CELL))
            bounds = cell.getbbox()
            if bounds is None:
                raise ValueError(f"Empty frame {row}/{col}")
            x,y,r,b = bounds
            x,y,r,b = max(0,x-GUARD),max(0,y-GUARD),min(CELL,r+GUARD),min(CELL,b+GUARD)
            # Reconstruct original alpha exactly from cropped data.
            restored = Image.new("L",(CELL,CELL))
            restored.paste(cell.crop((x,y,r,b)),(x,y))
            if restored.tobytes() != cell.tobytes():
                raise ValueError("Lost visible alpha")
            result.append([x,y,r-x,b-y])
    return result

def main():
    report = {"schema":1,"cell":CELL,"guard":GUARD,"families":{}}
    for name,path in SOURCES.items():
        before = hashlib.sha256(path.read_bytes()).hexdigest()
        with Image.open(path) as image:
            frames = measure(image)
        if hashlib.sha256(path.read_bytes()).hexdigest() != before:
            raise ValueError("Original atlas changed")
        area = sum(w*h for x,y,w,h in frames)
        full = len(frames)*CELL*CELL
        report["families"][name] = {"sha256":before,"frames":frames,"area":area,"full_area":full}
        print(f"SPRITE_BOUNDS {name} frames={len(frames)} submitted_area={area}/{full} reduction={100*(1-area/full):.2f}%")
    OUT.write_text(json.dumps(report,separators=(",",":")),encoding="utf-8")
    print("PASS 0.95.5 all 352 guarded directional frame bounds preserve alpha")

if __name__ == "__main__":
    main()
