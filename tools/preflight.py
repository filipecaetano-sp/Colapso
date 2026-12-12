"""Cheap deterministic checks before CI spends minutes on art or Android."""
from pathlib import Path
import ast
from build_config import read_config
from operator_contract import check_sources
import re
import xml.etree.ElementTree as ET
project = Path("project.godot").read_text()
preset = Path("export_presets.cfg").read_text()
config = read_config()
version = config["COLAPSO_VERSION"]
assert 'gradle_build/use_gradle_build=true' in preset
assert 'textures/vram_compression/import_etc2_astc=true' in project
assert 'package/unique_name="com.filipecaetano.colapso.rebuild"' in preset
assert 'architectures/arm64-v8a=true' in preset and 'architectures/x86_64=true' in preset
icon = re.search(r'(?m)^config/icon="res://([^"]+)"$',project).group(1)
assert Path(icon).is_file()
root=ET.parse(icon).getroot()
assert root.tag.endswith("svg")
for folder in ("art","tools","tests"):
    for path in Path(folder).rglob("*.py"):
        ast.parse(path.read_text(),filename=str(path))
assert Path("scenes/laboratory.tscn").exists()
check_sources()
# Version-sensitive shell/CI consumers must not reintroduce pinned versions.
for filename in (".github/workflows/android.yml","tools/emulator_test.sh","tools/verify_apk.py","tools/visual_gate.py"):
    contents=Path(filename).read_text()
    assert not re.search(r'Colapso-\d+\.\d+\.\d+\.apk|versionCode=[\d]+\s|versionName=\x27\d+|meta\["version"\]\s*==\s*"\d+\.',contents), f"Hardcoded version in {filename}"
print("PASS source syntax, version, APK preset, icon, platform and texture configuration:",version)
