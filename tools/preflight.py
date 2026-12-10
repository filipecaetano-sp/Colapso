"""Cheap deterministic checks before CI spends minutes on art or Android."""
from pathlib import Path
import ast
import re
import xml.etree.ElementTree as ET
project = Path("project.godot").read_text()
preset = Path("export_presets.cfg").read_text()
version = re.search(r'(?m)^config/version="([^"]+)"$', project).group(1)
assert re.search(r'(?m)^version/name="'+re.escape(version)+r'"$', preset)
assert re.search(r'(?m)^version/code=[1-9][0-9]*$',preset)
assert f'export_path="build/Colapso-{version}.apk"' in preset
assert 'gradle_build/use_gradle_build=true' in preset
assert 'textures/vram_compression/import_etc2_astc=true' in project
assert 'package/unique_name="com.filipecaetano.colapso.rebuild"' in preset
assert 'architectures/arm64-v8a=true' in preset and 'architectures/x86_64=true' in preset
icon = re.search(r'(?m)^config/icon="res://([^"]+)"$',project).group(1)
assert Path(icon).is_file()
root=ET.parse(icon).getroot()
assert root.tag.endswith("svg")
for folder in ("art","tools","tests"):
    for path in Path(folder).glob("*.py"):
        ast.parse(path.read_text(),filename=str(path))
assert Path("scenes/laboratory.tscn").exists()
print("PASS source syntax, version, APK preset, icon, platform and texture configuration")
