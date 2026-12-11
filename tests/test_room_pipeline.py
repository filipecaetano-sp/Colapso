"""Cheap CI guards for the first room transition; Godot still parses every script."""
from pathlib import Path
import re
import unittest

class RoomPipelineTests(unittest.TestCase):
    def test_weakref_never_infers_variant(self):
        for folder in ("scripts","tests"):
            for path in Path(folder).glob("*.gd"):
                for line in path.read_text().splitlines():
                    self.assertIsNone(re.search(r"\bvar\s+\w+\s*:=\s*weakref\s*\([^)]*\)\s*$",line),f"{path}: explicitly type or cast weakref")
    def test_independent_triage_source(self):
        source=Path("art/render_triage.py").read_text()
        for token in ("blender_library","source_cache","production_lock.json","material_profile(","place_model("):
            self.assertNotIn(token,source)
        self.assertIn('triage_generated',source)
        self.assertIn("PASS original triage room",source)
    def test_transition_validation_precedes_export(self):
        source=Path(".github/workflows/android.yml").read_text()
        render=source.index("art/render_triage.py 2>&1")
        check=source.index("tools/check_triage.py",render)
        test=source.index("PASS real room transition",check)
        export=source.index("Export signed APK and validate",test)
        self.assertLess(render,check)
        self.assertLess(check,test)
        self.assertLess(test,export)

    def test_pharmacy_is_independent_and_checked_before_export(self):
        source=Path("art/render_pharmacy.py").read_text()
        for token in ("blender_library","source_cache","production_lock.json","material_profile(","place_model("):
            self.assertNotIn(token,source)
        self.assertIn("pharmacy_generated",source)
        workflow=Path(".github/workflows/android.yml").read_text()
        render=workflow.index("art/render_pharmacy.py 2>&1")
        check=workflow.index("tools/check_pharmacy.py",render)
        gate=workflow.index("PASS two selectable routes",check)
        export=workflow.index("Export signed APK and validate",gate)
        self.assertLess(render,check)
        self.assertLess(check,gate)
        self.assertLess(gate,export)
