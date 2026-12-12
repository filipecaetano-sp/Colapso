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

    def test_checkpoint_gate_and_write_order(self):
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertLess(workflow.index("PASS durable checkpoints"),workflow.index("Export signed APK and validate"))
        manager=Path("scripts/lab_room_manager.gd").read_text()
        self.assertLess(manager.index('lab._save_boundary("won")'),manager.index("_load_destination.call_deferred"))
        self.assertLess(manager.index("lab._write_checkpoint(checkpoint)"),manager.index("lab._replace_room(destination"))
        source=Path("scripts/lab_checkpoint.gd").read_text()
        # Scope each ordering assertion to the actual atomic write transaction.
        # The intentionally destructive debug reset is a separate function.
        write=source.split("func write(payload: Dictionary) -> bool:",1)[1].split("\nfunc ",1)[0]
        flush=write.index("file.flush()")
        verify=write.index("_read(temporary)")
        remove=write.index("DirAccess.remove_absolute")
        rename=write.index("DirAccess.rename_absolute")
        reread=write.index("_read(final)")
        self.assertLess(flush,verify)
        self.assertLess(verify,remove)
        self.assertLess(remove,rename)
        self.assertLess(rename,reread)
        self.assertIn('signed_text.sha256_text()',write)

    def test_debug_reset_is_separate_and_narrow(self):
        source=Path("scripts/lab_checkpoint.gd").read_text()
        reset=source.split("func clear_campaign() -> bool:",1)[1].split("\nfunc ",1)[0]
        self.assertIn("range(2)",reset)
        self.assertIn('["",".tmp"]',reset)
        self.assertIn("_slot(index)+str(suffix)",reset)
        self.assertEqual(reset.count("DirAccess.remove_absolute"),1)
        self.assertNotIn("get_files",reset)
        self.assertNotIn("list_dir",reset)
        lab=Path("scripts/laboratory.gd").read_text()
        self.assertLess(lab.index("LabTestPolicy.should_reset("),lab.index("checkpoint.clear_campaign()"))
        self.assertLess(lab.index("checkpoint.clear_campaign()"),lab.index("checkpoint.read_latest()"))
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertLess(workflow.index("PASS narrow campaign reset preserves unrelated files"),workflow.index("Export signed APK and validate"))

    def test_campaign_room_gates_and_cache_independence(self):
        source=Path("art/render_campaign_rooms.py").read_text()
        for token in ("blender_library","source_cache","production_lock.json","material_profile(","place_model("):
            self.assertNotIn(token,source)
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertLess(workflow.index("art/render_campaign_rooms.py --"),workflow.index("PASS seven-room campaign"))
        self.assertLess(workflow.index("PASS seven-room campaign"),workflow.index("Export signed APK and validate"))
        self.assertIn("security_cache.outputs.cache-hit",workflow)
        self.assertIn("generators_cache.outputs.cache-hit",workflow)
        self.assertLess(workflow.index("campaign_room_cases.py"),workflow.index("Install pinned Blender"))
        for room in ("security","generators"):
            self.assertLess(workflow.index(f"tools/check_campaign_room.py {room}"),workflow.index(f"Cache validated {room} room"))
        checker=Path("tools/check_campaign_room.py").read_text()
        self.assertNotIn('root/"triage.png"',checker)
        self.assertEqual(checker.count("Image.open(backdrop)"),2)

    def test_macro_material_pipeline_and_latest_visual_gate(self):
        import json
        catalog=json.loads(Path("art/macro_materials.json").read_text())
        self.assertEqual({e["source_id"] for e in catalog["materials"]},{"Concrete033","Tiles142","PaintedMetal006"})
        self.assertTrue(all(e["license"]=="CC0-1.0" for e in catalog["materials"]))
        workflow=Path(".github/workflows/android.yml").read_text()
        self.assertLess(workflow.index("tools/fetch_macro_materials.py 2>&1"),workflow.index("art/render_large_reception.py 2>&1"))
        self.assertLess(workflow.index("tools/compare_previous_opening.py"),workflow.index("Export signed APK and validate"))
        self.assertIn("art/macro_pbr.py",workflow)
        render=Path("art/render_large_reception.py").read_text()
        for key in ("macro_concrete","macro_tiles","macro_metal"):
            self.assertIn(key,render)

    def test_military_v2_pipeline(self):
        workflow=Path(".github/workflows/android.yml").read_text()
        # Cache hashes mention validators before they execute. Match actual commands,
        # separately in the integration and parallel actor jobs.
        build = workflow.split("\n  actor_bake:", 1)[0]
        actor = workflow.split("\n  actor_bake:", 1)[1].split("\n  source_gate:", 1)[0]
        for job in (build, actor):
            smoke = job.index("art/render_operator_v2.py -- production --smoke")
            preview = job.index("python tools/check_operator_v4_smoke.py", smoke)
            render = job.index("art/render_operator_v2.py -- production --resume-smoke", preview)
            pack = job.index("python tools/pack_operator_v2.py", render)
            validate = job.index("run: python3 tools/check_operator_v2.py", pack)
            self.assertLess(smoke, preview)
            self.assertLess(preview, render)
            self.assertLess(render, pack)
            self.assertLess(pack, validate)
            self.assertLess(validate, job.index("Cache validated military V2 art", validate))
        self.assertLess(build.index("run: python3 tools/check_operator_v2.py"),
                        build.index("PASS production military operator V2"))
        self.assertLess(build.index("PASS production military operator V2"),
                        build.index("Export signed APK and validate"))
        self.assertIn("art/operator_v2_generated/operator.json",Path("scripts/laboratory.gd").read_text())
