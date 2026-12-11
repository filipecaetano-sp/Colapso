import importlib.util, unittest
from tools.build_config import read_config
from PIL import Image,ImageDraw
spec=importlib.util.spec_from_file_location("visual_gate","tools/visual_gate.py")
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class RuntimeVisualTests(unittest.TestCase):
    def setUp(self):
        self.old=Image.new("RGB",(1600,1040),(95,110,95))
        self.new=Image.new("RGB",(1600,1040),(35,55,45))
        draw=ImageDraw.Draw(self.new)
        draw.rectangle((400,300,850,650),fill=(160,125,70))
        self.meta={"request":"test-1","version":read_config()["COLAPSO_VERSION"],"revision":"quarantine_real_props_v1","props":22,"directions":48,"viewport":[1280,720],"image":[1280,720],"canvas":[1,0,0,1,-100,-160]}
        self.frame=m.project_reference(self.new,self.meta,(1280,720))
    def test_new_frame_passes(self):
        result=m.verify_runtime(self.old,self.new,self.frame,self.meta,"test-1",self.meta["version"],self.meta["revision"],48)
        self.assertGreater(result["closer_to_new_fraction"],.9)
    def test_old_frame_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,m.project_reference(self.old,self.meta,(1280,720)),self.meta,"test-1",self.meta["version"],self.meta["revision"],48)
    def test_black_frame_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,Image.new("RGB",(1280,720)),self.meta,"test-1",self.meta["version"],self.meta["revision"],48)
    def test_stale_nonce_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,self.frame,self.meta,"other",self.meta["version"],self.meta["revision"],48)
    def test_portrait_frame_fails(self):
        meta=dict(self.meta,image=[720,1280],viewport=[720,1280])
        with self.assertRaisesRegex(AssertionError,"landscape"):
            m.verify_runtime(self.old,self.new,Image.new("RGB",(720,1280)),meta,"test-1",self.meta["version"],self.meta["revision"],48)

    def test_wrong_version_fails(self):
        meta=dict(self.meta,version="0.0.0")
        with self.assertRaisesRegex(AssertionError,"Frame version"):
            m.verify_runtime(self.old,self.new,self.frame,meta,"test-1",self.meta["version"],self.meta["revision"],48)
    def test_wrong_direction_count_fails(self):
        meta=dict(self.meta,directions=8)
        with self.assertRaisesRegex(AssertionError,"direction count"):
            m.verify_runtime(self.old,self.new,self.frame,meta,"test-1",self.meta["version"],self.meta["revision"],48)
    def test_wrong_scene_fails(self):
        meta=dict(self.meta,revision="other")
        with self.assertRaisesRegex(AssertionError,"scene revision"):
            m.verify_runtime(self.old,self.new,self.frame,meta,"test-1",self.meta["version"],self.meta["revision"],48)

    def test_real_cli_reads_current_version_and_manifest(self):
        import json, os, subprocess, sys, tempfile
        from pathlib import Path
        with tempfile.TemporaryDirectory() as folder:
            root=Path(folder)
            for name,image in (("old",self.old),("new",self.new),("frame",self.frame)):
                image.save(root/(name+".png"))
            (root/"meta.json").write_text(json.dumps(self.meta))
            (root/"manifest.json").write_text(json.dumps({"visual_revision":self.meta["revision"],"operator":{"directions":[{}]*48}}))
            cmd=[sys.executable,"tools/visual_gate.py","--runtime",str(root/"old.png"),str(root/"new.png"),str(root/"frame.png"),str(root/"meta.json"),str(root/"manifest.json")]
            env=dict(os.environ,GITHUB_RUN_ID="test",GITHUB_RUN_ATTEMPT="1")
            result=subprocess.run(cmd,env=env,capture_output=True,text=True)
            self.assertEqual(result.returncode,0,result.stderr)
            self.assertTrue((root/"runtime-visual-metrics.json").is_file())
            (root/"meta.json").write_text(json.dumps(dict(self.meta,version="0.0.0")))
            result=subprocess.run(cmd,env=env,capture_output=True,text=True)
            self.assertNotEqual(result.returncode,0)
            self.assertIn("Frame version",result.stderr)
