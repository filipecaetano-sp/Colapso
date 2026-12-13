from pathlib import Path
import unittest
import sys
ROOT=Path(__file__).resolve().parents[1]
sys.path.insert(0,str(ROOT/"tools"))
from release_request import prepare,validate

class CIModesTests(unittest.TestCase):
    def test_release_marker(self):
        cfg={"COLAPSO_VERSION":"0.0.34","COLAPSO_VERSION_CODE":"34"}
        data=prepare(cfg,"New infected batch")
        self.assertEqual(data["version_code"],34)
        self.assertEqual(validate(data,cfg),data)
        for bad in ({**data,"version":"0.0.33"},{**data,"version_code":33},{**data,"reason":""},{**data,"version_code":True}):
            with self.assertRaises(ValueError):
                validate(bad,cfg)
        self.assertEqual(validate(data),data)
    def test_full_pipeline_only_for_release_request(self):
        full=(ROOT/".github/workflows/android.yml").read_text()
        header=full[:full.index("permissions:")]
        self.assertIn("'.github/release-request.json'",header)
        self.assertNotIn("paths-ignore:",header)
        self.assertIn("workflow_dispatch:",header)
        self.assertIn("tools/release_request.py --validate",full)
        self.assertIn("cancel-in-progress: false",full)
        for gate in ("Parse all GDScript","Import Godot resources and run laboratory test","Export signed APK and validate","Install and launch actual APK","Publish verified laboratory APK"):
            self.assertIn(gate,full)
    def test_apk_artifact_transport_does_not_block_runtime_or_release(self):
        full=(ROOT/".github/workflows/android.yml").read_text()
        self.assertNotIn("Store APK candidate before runtime verification",full)
        export=full.index("Export signed APK and validate")
        runtime=full.index("Install and launch actual APK")
        framebuffer=full.index("Validate actual fresh Godot framebuffer")
        publish=full.index("Publish verified laboratory APK")
        fallback=full.index("Preserve tested APK only if release publication fails")
        self.assertTrue(export<runtime<framebuffer<publish<fallback)
        self.assertIn("if: failure() && steps.publish_verified.outcome == 'failure'",full)
        self.assertIn("continue-on-error: true",full[fallback:full.index("  actor_bake:")])
        self.assertIn('cmp "$COLAPSO_APK" "/tmp/release-check/$(basename "$COLAPSO_APK")"',full[publish:fallback])
    def test_fast_pipeline_no_apk_or_render(self):
        fast=(ROOT/".github/workflows/fast-ci.yml").read_text()
        self.assertIn("cancel-in-progress: true",fast)
        self.assertIn("  source:",fast)
        self.assertIn("  godot:",fast)
        self.assertIn("tools/preflight.py",fast)
        self.assertIn("--check-only --script",fast)
        self.assertIn("tests/enemy_logic_test.gd",fast)
        for banned in ("--export-debug","Install pinned Blender","gh release create","keystore"):
            self.assertNotIn(banned,fast)
    def test_tool_caches_not_signing(self):
        full=(ROOT/".github/workflows/android.yml").read_text()
        fast=(ROOT/".github/workflows/fast-ci.yml").read_text()
        self.assertIn("colapso-godot-linux-x64-",fast)
        self.assertIn("colapso-godot-linux-x64-",full)
        self.assertIn("colapso-android-template-",full)
        self.assertIn("colapso-rebuild-signing-v1",full)
