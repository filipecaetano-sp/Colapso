"""Reject a release that merely changes a version label or legacy comparison."""
import json
from pathlib import Path
from PIL import Image,ImageChops
previous=Image.open("/tmp/reception-031-panel.png").convert("RGB")
current=Image.open("build/reception-opening-comparison.png").convert("RGB")
assert previous.size==current.size==(2560,720)
old=previous.crop((1280,0,2560,720))
new=current.crop((1280,0,2560,720))
r,g,b=ImageChops.difference(old,new).split()
maximum=ImageChops.lighter(ImageChops.lighter(r,g),b)
fraction=sum(maximum.histogram()[16:])/(1280*720)
assert fraction>=.08,f"Insufficient change vs immediately previous release: {fraction:.2%}"
panel=Image.new("RGB",(2560,720));panel.paste(old,(0,0));panel.paste(new,(1280,0))
panel.save("build/reception-031-vs-current.png")
Path("build/reception-visual-delta.json").write_text(json.dumps({"baseline":"0.0.31","changed_fraction":fraction,"threshold":16},indent=2))
print(f"PASS actual previous-release visual delta {fraction:.2%}")
