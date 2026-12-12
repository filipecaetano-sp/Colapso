from pathlib import Path
import json, unittest
class MacroPipelineTests(unittest.TestCase):
    def test_all_new_sectors_in_catalog_and_export(self):
        layouts=json.loads(Path("art/sector_layouts.json").read_text())
        self.assertEqual(set(layouts),{"triage","pharmacy","security","generators","laboratory"})
        catalog=Path("scripts/lab_room_catalog.gd").read_text()
        export=Path("export_presets.cfg").read_text()
        for room,spec in layouts.items():
            self.assertIn(f"art/{room}_macro_generated/{room}.json",catalog)
            self.assertIn(f"art/{room}_macro_generated/*.json",export)
            self.assertGreaterEqual(len(spec["walls"]),4)
            self.assertGreaterEqual(sum(len(points) for _,points in spec["groups"]),15)
        self.assertEqual(len({json.dumps(s["walls"]) for s in layouts.values()}),5)
    def test_full_gate(self):
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertLess(workflow.index("tools/build_macro_sectors.py triage"),workflow.index("tools/check_macro_sectors.py"))
        self.assertLess(workflow.index("PASS all seven production rooms"),workflow.index("Export signed APK and validate"))
