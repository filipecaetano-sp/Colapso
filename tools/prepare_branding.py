"""Verify the exact user-approved PNGs before Godot import. No conversion."""
from pathlib import Path
from hashlib import sha256
from PIL import Image

root = Path("assets/art/branding")
expected = {
    "wallpaper.png": ("e131e9c07e7dde4804baf411d1c57dd47a425e595bade686bf5129802a480f0c", (1672, 941), "RGB"),
    "loading.png": ("f55c3491117ceeef25127a8aa2be858cc600f635fd5568490992ecf3d9ab93a8", (1672, 941), "RGB"),
    "icon.png": ("99f563d21460d16bc2ac23950d5753e9f05b6bb4e9bd1565fbb5a90f3bcb400c", (1254, 1254), "RGB"),
    "logo.png": ("3a8529886a860c8118586b3286b8e18820627ba3d616e4d6b51835fed36f1afd", (1672, 941), "RGBA"),
}
for name, (digest, size, mode) in expected.items():
    path = root / name
    if not path.is_file():
        raise SystemExit(f"Missing approved brand asset: {name}")
    if sha256(path.read_bytes()).hexdigest() != digest:
        raise SystemExit(f"Approved image checksum mismatch: {name}")
    with Image.open(path) as im:
        if im.format != "PNG" or im.size != size or im.mode != mode:
            raise SystemExit(f"Unexpected format, dimensions or channels: {name}")
        im.verify()
    print(f"Verified {name}: {size[0]}x{size[1]} {mode}")
project = Path("project.godot").read_text()
preset = Path("export_presets.cfg").read_text()
assert 'boot_splash/image="res://assets/art/branding/wallpaper.png"' in project
assert 'config/icon="res://assets/art/branding/icon.png"' in project
assert 'launcher_icons/main_192x192="res://assets/art/branding/icon.png"' in preset
print("PASS 0.89 four exact branding originals, boot splash and Android launcher")
