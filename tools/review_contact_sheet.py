"""Validate review renders and assemble one labelled contact sheet per kit."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

OUT = Path("build/asset-review")

def main():
    rows = json.loads((OUT / "review.json").read_text())["candidates"]
    assert len(rows) == 24 and len({r["id"] for r in rows}) == 24
    groups = {}
    for row in rows:
        assert row["status"] == "review_pending"
        with Image.open(OUT / row["preview"]) as image:
            assert image.size == (512, 512) and image.mode == "RGBA", row["id"]
            image.load()
            alpha = image.getchannel("A")
            box = alpha.getbbox()
            assert box and box[0] > 0 and box[1] > 0 and box[2] < 512 and box[3] < 512, row["id"]
            coverage = sum(alpha.histogram()[16:]) / (512*512)
            assert .002 < coverage < .8, (row["id"], coverage)
            row["visible_fraction"] = round(coverage, 5)
        groups.setdefault(row["kit"], []).append(row)
    font = ImageFont.load_default(size=18)
    heading = ImageFont.load_default(size=26)
    for kit, candidates in groups.items():
        assert len(candidates) == 6
        sheet = Image.new("RGB", (3*320, 64+2*358), (24, 28, 30))
        draw = ImageDraw.Draw(sheet)
        draw.text((16, 14), f"COLAPSO / {kit} / REVIEW ONLY", font=heading, fill=(231, 235, 229))
        for i, row in enumerate(candidates):
            x, y = (i%3)*320, 64+(i//3)*358
            with Image.open(OUT / row["preview"]) as image:
                tile = image.resize((300, 300), Image.Resampling.LANCZOS)
                sheet.paste(tile, (x+10, y+4), tile)
            draw.text((x+10, y+310), row["id"].split("__",1)[1], font=font, fill=(230, 230, 230))
            draw.text((x+10, y+332), "CC0 / not approved", font=font, fill=(160, 172, 175))
        sheet.save(OUT / f"{kit}-contact.png")
    (OUT / "review.json").write_text(json.dumps({"schema": 1, "candidates": rows}, indent=2))
    print("PASS 24 nonblank renders and four labelled contact sheets")

if __name__ == "__main__":
    main()
