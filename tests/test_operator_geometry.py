import sys, unittest
from collections import Counter
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from operator_geometry import boot_geometry, UPPER, SOLE

class BootGeometryTests(unittest.TestCase):
    def test_closed_mirrored_anatomical_boot(self):
        for component,profile in (("upper",UPPER),("sole",SOLE)):
            left,faces=boot_geometry(-1,component)
            right,_=boot_geometry(1,component)
            self.assertEqual(len(left),320)
            self.assertEqual(len(faces),290)
            self.assertEqual({(round(-x,8),round(y,8),round(z,8)) for x,y,z in left},
                             {(round(x,8),round(y,8),round(z,8)) for x,y,z in right})
            edges=Counter(tuple(sorted((a,b))) for face in faces for a,b in zip(face,face[1:]+face[:1]))
            self.assertEqual(set(edges.values()),{2})
            self.assertLess(max(x for x,y,z in left)-min(x for x,y,z in left),.17)
            self.assertLess(max(y for x,y,z in left)-min(y for x,y,z in left),.29)
            self.assertLess(profile[0][2],profile[3][2]*.2)
            self.assertLess(profile[6][2],profile[3][2]*.82)
            self.assertLess(profile[-1][2],profile[3][2]*.2)
        self.assertAlmostEqual(min(z for x,y,z in boot_geometry(1,"sole")[0]),-.125)
    def test_renderer_and_cache_contract(self):
        src=Path("art/render_operator_v2.py").read_text()
        self.assertIn('shaped_boot("Anatomical leather vamp"',src)
        self.assertNotIn('box("Armored tactical boot"',src)
        self.assertIn('ranger_anatomical_v5',Path("scripts/operator.gd").read_text())
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertEqual(workflow.count("art/operator_geometry.py"),4)

    def test_runtime_revision_matches_renderer_and_validator(self):
        import re
        renderer=Path("art/render_operator_v2.py").read_text()
        checker=Path("tools/check_operator_v2.py").read_text()
        runtime=Path("scripts/operator.gd").read_text()
        startup=Path("scripts/laboratory.gd").read_text()
        for field,constant in (("visual_revision","PRODUCTION_VISUAL"),("skin_revision","PRODUCTION_SKIN"),("boot_profile","PRODUCTION_BOOT")):
            value=re.search(r'const '+constant+r' := "([^"]+)"',runtime).group(1)
            self.assertIn(f'manifest["operator"]["{field}"]="{value}"',renderer)
            self.assertIn(f'operator["{field}"]=="{value}"',checker)
            self.assertIn(f'spec.get("{field}","")',runtime)
        self.assertIn("Operator.production_manifest_error(raw)",startup)
        self.assertNotIn('omega_assault_v4',startup)
        self.assertIn("LabOperator.production_manifest_error(raw)",Path("tests/production_manifest_test.gd").read_text())
        self.assertIn("opening.ready_for_test",Path("tests/production_manifest_test.gd").read_text())
