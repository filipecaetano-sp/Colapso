import importlib.util, unittest
from PIL import Image,ImageDraw
spec=importlib.util.spec_from_file_location("visual_gate","tools/visual_gate.py")
m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
class RuntimeVisualTests(unittest.TestCase):
    def setUp(self):
        self.old=Image.new("RGB",(1600,1040),(95,110,95))
        self.new=Image.new("RGB",(1600,1040),(35,55,45))
        draw=ImageDraw.Draw(self.new)
        draw.rectangle((400,300,850,650),fill=(160,125,70))
        self.meta={"request":"test-1","version":"0.0.7","revision":"quarantine_real_props_v1","props":22,"directions":24,"viewport":[1280,720],"image":[1280,720],"canvas":[1,0,0,1,-100,-160]}
        self.frame=m.project_reference(self.new,self.meta,(1280,720))
    def test_new_frame_passes(self):
        result=m.verify_runtime(self.old,self.new,self.frame,self.meta,"test-1")
        self.assertGreater(result["closer_to_new_fraction"],.9)
    def test_old_frame_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,m.project_reference(self.old,self.meta,(1280,720)),self.meta,"test-1")
    def test_black_frame_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,Image.new("RGB",(1280,720)),self.meta,"test-1")
    def test_stale_nonce_fails(self):
        with self.assertRaises(AssertionError):m.verify_runtime(self.old,self.new,self.frame,self.meta,"other")
    def test_portrait_frame_fails(self):
        meta=dict(self.meta,image=[720,1280],viewport=[720,1280])
        with self.assertRaisesRegex(AssertionError,"landscape"):
            m.verify_runtime(self.old,self.new,Image.new("RGB",(720,1280)),meta,"test-1")
