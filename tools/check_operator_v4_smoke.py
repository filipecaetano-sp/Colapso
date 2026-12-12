"""Reject bad framing and non-moving art before the full operator batch."""
from pathlib import Path
import sys
from PIL import Image, ImageChops
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from operator_pose_v2 import smoke_frames, LAYER_CLIPS, CLIP_COUNTS
root=Path("art/operator_v2_generated")
clips={layer:{clip:CLIP_COUNTS[clip] for clip in names} for layer,names in LAYER_CLIPS.items()}
expected=set()
for index in range(0,48,12):
    for layer,actions in clips.items():
        for clip,count in actions.items():
            for frame in smoke_frames(layer,clip,count):
                name=f"military_v2_{layer}_{index}_{clip}_{frame}.png"
                expected.add(name)
                with Image.open(root/name) as im:
                    assert im.size==(256,256)
                    box=im.convert("RGBA").getchannel("A").getbbox()
                    assert box and min(box[:2])>0 and max(box[2:])<256,(name,box)
assert len(expected)==4*2*sum(map(len,LAYER_CLIPS.values())) and {p.name for p in root.glob("*.png")}==expected
# A single projection may hide a moving limb; require visible silhouette
# movement across the four views, not a different image at every angle.
for clip,count in clips["lower"].items():
    if clip=="idle":
        continue
    first, second=smoke_frames("lower",clip,count)
    changed=[]
    for index in range(0,48,12):
        with Image.open(root/f"military_v2_lower_{index}_{clip}_{first}.png") as a, Image.open(root/f"military_v2_lower_{index}_{clip}_{second}.png") as b:
            delta=ImageChops.difference(a.convert("RGBA").getchannel("A"),b.convert("RGBA").getchannel("A"))
            changed.append(sum(delta.histogram()[32:]))
    assert sum(changed)>=32, (clip,changed)

# Check that the new posture differs visibly from the aimed stance.
changed=0
for index in range(0,48,12):
    with Image.open(root/f"military_v2_upper_{index}_carry_idle_0.png") as a, Image.open(root/f"military_v2_upper_{index}_idle_0.png") as b:
        delta=ImageChops.difference(a.convert("RGBA").getchannel("A"),b.convert("RGBA").getchannel("A"))
        changed+=sum(delta.histogram()[32:])
assert changed>=64, ("carry",changed)
print("PASS Ranger expanded smoke frames and native framing")

# Combine independently rendered body layers using their original ground anchor.
preview=Image.new("RGB",(4*256,4*256),(70,78,80))
for col,index in enumerate(range(0,48,12)):
    for row,(upper_clip,lower_clip) in enumerate((("idle","idle"),("carry_idle","idle"),("carry_run","run"),("raise","idle"))):
        cell=Image.new("RGBA",(256,256),(0,0,0,0))
        for layer in ("lower","upper"):
            clip=upper_clip if layer=="upper" else lower_clip
            frame=CLIP_COUNTS[clip]//2 if clip=="raise" else 0
            with Image.open(root/f"military_v2_{layer}_{index}_{clip}_{frame}.png") as im:
                cell.alpha_composite(im.convert("RGBA"))
        preview.paste(cell,(col*256,row*256),cell)
Path("build").mkdir(exist_ok=True)
preview.save("build/operator-v4-preview.png")

# Preserve a second view at the approximate mobile gameplay pixel scale.
preview.resize((int(preview.width*.86),int(preview.height*.86)),Image.Resampling.LANCZOS).save("build/operator-v5-game-scale.png")
