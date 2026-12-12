"""Read the production actor identity from the actual Godot loader.

No revision literals are duplicated in the Android package validator.
Keep this module outside the render cache keys: verifier changes do not
invalidate previously validated sprites.
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OPERATOR_PATH = "art/operator_v2_generated/operator.json"
FIELDS = {"visual_revision": "PRODUCTION_VISUAL",
          "skin_revision": "PRODUCTION_SKIN",
          "boot_profile": "PRODUCTION_BOOT"}

def expected_identity(root=ROOT):
    source = (root/"scripts/operator.gd").read_text()
    result = {}
    for field, constant in FIELDS.items():
        matches = re.findall(r'^const '+constant+r' := "([^"]+)"$', source, re.M)
        if len(matches) != 1:
            raise ValueError("Missing or ambiguous runtime operator constant: "+constant)
        result[field] = matches[0]
    return result

def validate_identity(spec, expected):
    if not isinstance(spec, dict):
        raise ValueError("Missing production operator object")
    for field, value in expected.items():
        if spec.get(field) != value:
            raise ValueError(f"Operator {field}: expected {value!r}, got {spec.get(field)!r}")
    polygons = spec.get("source_mesh_polygons")
    if type(polygons) is not int or polygons < 10000:
        raise ValueError("Invalid production operator polygon count")

def validate_embedded_operator(archive, source, baseline, expected):
    names = set(archive.namelist())
    embedded = json.loads(archive.read("assets/"+OPERATOR_PATH))
    validate_identity(source, expected)
    validate_identity(embedded, expected)
    if embedded != source:
        raise ValueError("APK embedded operator differs from validated source")
    if len(embedded["directions"]) != 48 or not set(baseline["clips"]).issubset(embedded["clips"]):
        raise ValueError("APK operator direction/animation contract differs from baseline")
    textures = {Path(n).name for n in names if n.endswith(".ctex")}
    for direction in embedded["directions"]:
        for layer in ("upper", "lower"):
            for path in direction[layer].values():
                name = Path(path).name
                if not name.startswith("military_v2_") or not any(name in t for t in textures):
                    raise ValueError("Missing APK operator texture: "+name)
    return embedded

def check_sources(root=ROOT):
    expected = expected_identity(root)
    renderer = (root/"art/render_operator_v2.py").read_text()
    checker = (root/"tools/check_operator_v2.py").read_text()
    verifier = (root/"tools/verify_apk.py").read_text()
    startup = (root/"scripts/laboratory.gd").read_text()
    for field, value in expected.items():
        if f'manifest["operator"]["{field}"]="{value}"' not in renderer:
            raise ValueError("Renderer and runtime operator identity differ: "+field)
        if f'operator["{field}"]=="{value}"' not in checker:
            raise ValueError("Art validator and runtime operator identity differ: "+field)
    if "validate_embedded_operator(z," not in verifier or "expected_identity()" not in verifier:
        raise ValueError("APK validator must use runtime operator identity")
    if re.search(r'\["(?:skin_revision|boot_profile)"\]\s*==\s*["\']', verifier):
        raise ValueError("APK validator must not hardcode an operator skin/boot revision")
    if "Operator.production_manifest_error(raw)" not in startup:
        raise ValueError("Production startup must use the shared Godot identity")
    return expected

if __name__ == "__main__":
    expected = check_sources()
    validate_identity(json.loads((ROOT/OPERATOR_PATH).read_text()), expected)
    print("PASS Android operator packaging identity before export", expected["skin_revision"])
