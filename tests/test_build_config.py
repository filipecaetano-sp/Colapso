import tempfile
import unittest
from pathlib import Path
from tools.build_config import read_config

class BuildConfigTests(unittest.TestCase):
    def test_real_project(self):
        self.assertTrue(read_config()["COLAPSO_APK"].endswith(".apk"))

    def test_future_version_without_script_changes(self):
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            (root/"project.godot").write_text('config/version="2.1.23"\n')
            (root/"export_presets.cfg").write_text('version/name="2.1.23"\nversion/code=88\nexport_path="build/Colapso-2.1.23.apk"\n')
            self.assertEqual(read_config(root)["COLAPSO_VERSION_CODE"],"88")
            self.assertEqual(read_config(root)["COLAPSO_APK"],"build/Colapso-2.1.23.apk")
            (root/"project.godot").write_text('config/version="2.1.24"\n')
            with self.assertRaisesRegex(ValueError,"Version mismatch"):
                read_config(root)
