import importlib.util
from pathlib import Path
import subprocess
import tempfile
import unittest
import os
spec=importlib.util.spec_from_file_location("configure_gradle",Path("tools/configure_gradle.py"))
module=importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
class BuildTools(unittest.TestCase):
    def test_patch_keeps_other_repositories_and_is_idempotent(self):
        raw="repositories {\n    google()\n    mavenCentral()\n    gradlePluginPortal()\n}\n"
        patched=module.patch(raw)
        self.assertIn(module.MIRROR,patched)
        self.assertIn("google()",patched)
        self.assertIn("gradlePluginPortal()",patched)
        self.assertEqual(module.patch(patched),patched)
    def test_unrecognized_template_refused(self):
        for raw in ["google()\n","mavenCentral()\nmavenCentral()\n"]:
            with self.assertRaises(ValueError):
                module.patch(raw)
    def test_retry_only_transient(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"sleep").write_text("#!/bin/sh\nexit 0\n")
            (root/"sleep").chmod(0o755)
            env=dict(os.environ,PATH=str(root)+os.pathsep+os.environ["PATH"])
            log=root/"log"
            cmd=["bash","tools/retry_network.sh",str(log),"bash","-c"]
            result=subprocess.run(cmd+["echo 'status code 429'; exit 4"],env=env,capture_output=True)
            self.assertEqual(result.returncode,4)
            self.assertTrue(Path(str(log)+".attempt-3").exists())
            log=root/"permanent"
            result=subprocess.run(["bash","tools/retry_network.sh",str(log),"bash","-c","echo 'Parse Error'; exit 2"],env=env,capture_output=True)
            self.assertEqual(result.returncode,2)
            self.assertFalse(Path(str(log)+".attempt-2").exists())
            log=root/"ok"
            result=subprocess.run(["bash","tools/retry_network.sh",str(log),"bash","-c","echo 'ok'"],env=env,capture_output=True)
            self.assertEqual(result.returncode,0)
if __name__=="__main__": unittest.main()
