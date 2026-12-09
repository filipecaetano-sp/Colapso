import unittest
from android_manifest_check import verify_manifest

ALIAS = """
E: manifest
  E: application
    E: activity
      A: android:name="com.godot.game.GodotApp"
      A: android:exported(0x01010010)=(type 0x12)0x0
    E: activity-alias
      A: android:name="com.godot.game.GodotAppLauncher"
      A: android:exported(0x01010010)=(type 0x12)0xffffffff
      A: android:targetActivity="com.godot.game.GodotApp"
      E: intent-filter
        E: action
          A: android:name="android.intent.action.MAIN"
        E: category
          A: android:name="android.intent.category.LAUNCHER"
    E: provider
      A: android:name="androidx.core.content.FileProvider"
      A: android:authorities="com.filipecaetano.colapso.fileprovider"
    E: provider
      A: android:name="androidx.startup.InitializationProvider"
      A: android:authorities="com.filipecaetano.colapso.androidx-startup"
"""

class ManifestTests(unittest.TestCase):
    def test_exported_alias(self):
        launchers, providers = verify_manifest(ALIAS)
        self.assertEqual(launchers, ["com.godot.game.GodotAppLauncher"])
        self.assertEqual(len(providers), 2)
    def test_duplicate(self):
        with self.assertRaisesRegex(AssertionError, "duplicate provider"):
            verify_manifest(ALIAS.replace(".androidx-startup", ".fileprovider"))
    def test_wrong_target(self):
        with self.assertRaisesRegex(AssertionError, "no enabled exported"):
            verify_manifest(ALIAS.replace('android:targetActivity="com.godot.game.GodotApp"', 'android:targetActivity="missing"'))
    def test_missing_launcher(self):
        with self.assertRaisesRegex(AssertionError, "no enabled exported"):
            verify_manifest(ALIAS.replace("android.intent.category.LAUNCHER", "android.intent.category.DEFAULT"))
    def test_non_exported_alias(self):
        with self.assertRaisesRegex(AssertionError, "no enabled exported"):
            verify_manifest(ALIAS.replace("0xffffffff", "0x0"))
if __name__ == "__main__":
    unittest.main()
