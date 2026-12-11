"""Fast guards against coupling the independent render to deleted furniture inputs."""
import ast
from pathlib import Path
import unittest

class InfectedPipelineTests(unittest.TestCase):
    def test_renderer_independent_of_external_art(self):
        source=Path("art/render_infected.py").read_text()
        tree=ast.parse(source)
        for node in ast.walk(tree):
            if isinstance(node,ast.ImportFrom):
                self.assertNotEqual(node.module,"blender_library")
            elif isinstance(node,ast.Import):
                self.assertNotIn("blender_library",[alias.name for alias in node.names])
        for token in ("production_lock.json","source_cache","material_profile(","place_model("):
            self.assertNotIn(token,source)
    def test_smoke_gate_precedes_full_render(self):
        workflow=Path(".github/workflows/android.yml").read_text()
        smoke=workflow.index("art/render_infected.py -- --smoke")
        gate=workflow.index("tools/check_infected_smoke.py",smoke)
        full=workflow.index("art/render_infected.py -- --resume-smoke",gate)
        pack=workflow.index("tools/pack_infected.py",full)
        self.assertLess(smoke,gate)
        self.assertLess(gate,full)
        self.assertLess(full,pack)
