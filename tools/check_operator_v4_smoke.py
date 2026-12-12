"""Reject bad framing and non-moving art before the full operator batch."""
from pathlib import Path
from PIL import Image, ImageChops
root=Path("art/operator_v2_generated")
clips={"upper":{"idle":4,"walk":10,"run":10,"fire":4,"reload":8},"lower":{"idle":4,"walk":10,"run":10,"strafe_left":12,"strafe_right":12}}
expected=set()
for index in range(0,48,12):
    for layer,actions in clips.items():
        for clip,count in actions.items():
            for frame in (0,count//2):
                name=f"military_v2_{layer}_{index}_{clip}_{frame}.png"
                expected.add(name)
                with Image.open(root/name) as im:
                    assert im.size==(256,256)
                    box=im.convert("RGBA").getchannel("A").getbbox()
                    assert box and min(box[:2])>0 and max(box[2:])<256,(name,box)
assert len(expected)==80 and {p.name for p in root.glob("*.png")}==expected
for index in range(0,48,12):
    for clip,count in clips["lower"].items():
        if clip=="idle":
            continue
        a=Image.open(root/f"military_v2_lower_{index}_{clip}_0.png").convert("RGBA")
        b=Image.open(root/f"military_v2_lower_{index}_{clip}_{count//2}.png").convert("RGBA")
        assert ImageChops.difference(a.getchannel("A"),b.getchannel("A")).getbbox(), (index,clip)

print("PASS Omega V4 smoke frames and native framing")

# Combine independently rendered body layers using their original ground anchor.
preview=Image.new("RGB",(4*256,2*256),(70,78,80))
for col,index in enumerate(range(0,48,12)):
    for row,clip in enumerate(("idle","run")):
        frame=0
        cell=Image.new("RGBA",(256,256),(0,0,0,0))
        for layer in ("lower","upper"):
            with Image.open(root/f"military_v2_{layer}_{index}_{clip}_{frame}.png") as im:
                cell.alpha_composite(im.convert("RGBA"))
        preview.paste(cell,(col*256,row*256),cell)
Path("build").mkdir(exist_ok=True)
preview.save("build/operator-v4-preview.png")

# Preserve a second view at the approximate mobile gameplay pixel scale.
preview.resize((int(preview.width*.86),int(preview.height*.86)),Image.Resampling.LANCZOS).save("build/operator-v5-game-scale.png")
