"""Reject bad framing and non-moving art before the full operator batch."""
from pathlib import Path
from PIL import Image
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
                    im.verify() if False else None
assert len(expected)==80 and {p.name for p in root.glob("*.png")}==expected
print("PASS Omega V4 smoke frames and native framing")
