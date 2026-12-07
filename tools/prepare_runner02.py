"""Prepare the uploaded Runner 02 source without resampling any pixels."""
import hashlib
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FOLDER = ROOT / "assets/art/infected02"
SOURCE = FOLDER / "103679.png"
DEST = FOLDER / "infectada02_runner.png"
SOURCE_BLOB = "f4bd82a0afb0726618620c9a8f2be10d4ee8d117"
CELL = 272
# Boundaries chosen from the actual uploaded 1264x848 sheet. They fall in
# the transparent gaps, including the nearly full-width poses in row 4.
XS = (0, 210, 422, 632, 845, 1057, 1264)
YS = (0, 212, 424, 636, 848)

def main():
    raw = SOURCE.read_bytes()
    blob = hashlib.sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest()
    if blob != SOURCE_BLOB:
        raise ValueError("Runner source changed: " + blob)
    with Image.open(SOURCE) as im:
        if im.mode != "RGBA" or im.size != (1264, 848):
            raise ValueError("Unexpected source dimensions or color mode")
        atlas = Image.new("RGBA", (6 * CELL, 4 * CELL))
        for index in range(24):
            col, row = index % 6, index // 6
            frame = im.crop((XS[col], YS[row], XS[col + 1], YS[row + 1]))
            bbox = frame.getchannel("A").getbbox()
            if index == 23:
                if bbox is not None:
                    raise ValueError("Last source cell must be transparent")
                continue
            if bbox is None:
                raise ValueError(f"Empty source pose {index}")
            sprite = frame.crop(bbox)
            w, h = sprite.size
            if min(w, h) < 50 or max(w, h) > CELL - 4:
                raise ValueError(f"Invalid pose bounds {index}: {sprite.size}")
            x = col * CELL + (CELL - w) // 2
            y = row * CELL + (CELL - h) // 2
            # Paste without a mask: preserves the original RGBA samples,
            # including partially transparent edge pixels.
            atlas.paste(sprite, (x, y))
            if atlas.crop((x, y, x + w, y + h)).tobytes() != sprite.tobytes():
                raise ValueError(f"Pixel mismatch in pose {index}")
            print(f"Runner pose {index:02d}: {w}x{h}, native pixels preserved")
        atlas.save(DEST, format="PNG", compress_level=6)
    with Image.open(DEST) as check:
        if check.mode != "RGBA" or check.size != (1632, 1088):
            raise ValueError("Invalid atlas output")
        for index in range(24):
            x, y = (index % 6) * CELL, (index // 6) * CELL
            bounds = check.crop((x,y,x+CELL,y+CELL)).getchannel("A").getbbox()
            if index == 23:
                if bounds is not None:
                    raise ValueError("Final atlas cell not blank")
            elif bounds is None or min(bounds[:2]) < 2 or max(bounds[2:]) > CELL-2:
                raise ValueError(f"Atlas pose not padded: {index}")
    digest = hashlib.sha256(DEST.read_bytes()).hexdigest()
    print("Runner SHA-256:", digest)
    print("PASS runner 02 23 native RGBA poses packed without resampling")

if __name__ == "__main__":
    main()
