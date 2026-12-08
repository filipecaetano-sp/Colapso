"""Prepare only app presentation images; never alter original user uploads."""
from pathlib import Path
from hashlib import sha256
from PIL import Image, ImageOps
import re

root = Path("assets/art/branding")
expected = {
    "logo.webp": ("cdb265426dfa1b56e009e7c043417736bc60a351151c4ff9028c5bddb8414089", (1672,941)),
    "icon.webp": ("f8b2481e22e523695c24b3e9c499896698b77bced5f61e5a34c6e0b63436ac4f", (1254,1254)),
    "loading.webp": ("b756260871c35e7f52073fe078cd72cd8c8b001a4c562992c1387987fe59f258", (1672,941)),
    "wallpaper.webp": ("63d1d7b2e291157624f5842fb21719aa714c9aaf1fef8d7345d048a4a89d9d34", (1672,941)),
}
missing = [name for name in expected if not (root/name).is_file()]
if missing:
    print("BRANDING OPTIONAL: awaiting user originals:", ", ".join(missing))
    raise SystemExit(0)
for name,(digest,size) in expected.items():
    path = root/name
    if sha256(path.read_bytes()).hexdigest()!=digest:
        raise SystemExit(f"Original branding bytes differ: {name}")
    with Image.open(path) as image:
        assert image.size == size, f"Wrong dimensions: {name}"
        image.verify()

# Godot's boot splash requires PNG. Android launcher source is PNG.
# Full-size WebP sources stay unchanged in Git and are used by the menu.
with Image.open(root/"wallpaper.webp") as image:
    ImageOps.fit(image.convert("RGB"),(1280,720),Image.Resampling.LANCZOS).save(root/"boot.png",optimize=True)
with Image.open(root/"icon.webp") as image:
    icon = image.convert("RGB")
    icon.resize((512,512),Image.Resampling.LANCZOS).save(root/"icon.png",optimize=True)
    icon.resize((192,192),Image.Resampling.LANCZOS).save(root/"launcher.png",optimize=True)
project = Path("project.godot")
text = project.read_text()
text = re.sub(r'^config/icon=.*$', 'config/icon="res://assets/art/branding/icon.png"',text,flags=re.M)
text = re.sub(r'^boot_splash/.*\n','',text,flags=re.M)
text = text.replace('[application]\n','[application]\nboot_splash/image="res://assets/art/branding/boot.png"\nboot_splash/use_filter=true\nboot_splash/bg_color=Color(0.03,0.04,0.05,1)\n')
project.write_text(text)
preset = Path("export_presets.cfg")
text = re.sub(r'^launcher_icons/main_192x192=.*\n','',preset.read_text(),flags=re.M)
text = text.replace('[preset.0.options]\n','[preset.0.options]\nlauncher_icons/main_192x192="res://assets/art/branding/launcher.png"\n')
preset.write_text(text)
print("PASS 0.89 four exact branding originals, boot splash and Android launcher")
