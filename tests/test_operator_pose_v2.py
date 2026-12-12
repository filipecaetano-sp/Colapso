import math
import unittest
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from operator_pose_v2 import GAITS,foot,joint_angles,body,smoke_frames,LAYER_CLIPS,CLIP_COUNTS,frame_phase,carry_amount

class OperatorPoseV2Tests(unittest.TestCase):
    def test_loop_and_ground_contact(self):
        for clip,(support,stride,lift,_) in GAITS.items():
            self.assertEqual(foot(clip,0,0),foot(clip,1,0))
            self.assertEqual(foot(clip,.5,0),foot(clip,0,1))
            for i in range(101):
                t=i/101
                y,z=foot(clip,t,0)
                self.assertLessEqual(abs(y),stride*.5+1e-9)
                self.assertGreaterEqual(z,0)
                self.assertLessEqual(z,lift+1e-9)
                if t<support:
                    self.assertEqual(z,0.)
                a,k,f=joint_angles(y,z)
                self.assertTrue(all(math.isfinite(v) for v in (a,k,f)))
                self.assertAlmostEqual(a+k+f,0.)
                self.assertGreaterEqual(k,0.)
            left=foot(clip,support-1e-7,0)
            right=foot(clip,support+1e-7,0)
            self.assertLess(math.dist(left,right),1e-5)
    def test_smoke_samples_not_mirrored_and_shared(self):
        for clip,count in (("walk",10),("run",10),("strafe_left",12),("strafe_right",12)):
            first,second=smoke_frames("lower",clip,count)
            self.assertEqual(first,0)
            self.assertTrue(0<second<count//2)
            gait="strafe" if clip.startswith("strafe") else clip
            a=sorted(foot(gait,first/count,i) for i in range(2))
            b=sorted(foot(gait,second/count,i) for i in range(2))
            self.assertNotEqual(a,b)
        for layer in ("upper","lower"):
            self.assertEqual(smoke_frames(layer,"idle",4),(0,2))
        self.assertEqual(smoke_frames("upper","reload",8),(0,4))
        source=Path("art/render_operator_v2.py").read_text()
        self.assertEqual(source.count("frame in smoke_frames(layer,clip,count)"),1)
        self.assertEqual(source.count("frame not in smoke_frames(layer,clip,count)"),1)
        self.assertIn("for frame in smoke_frames(layer,clip,count)",Path("tools/check_operator_v4_smoke.py").read_text())

    def test_expanded_animation_table(self):
        self.assertEqual(set(CLIP_COUNTS),set().union(*map(set,LAYER_CLIPS.values())))
        self.assertEqual(sum(map(len,LAYER_CLIPS.values()))*48,720)
        self.assertEqual(CLIP_COUNTS["walk"],16)
        self.assertEqual(CLIP_COUNTS["run"],16)
        self.assertEqual(CLIP_COUNTS["backpedal"],16)
        for clip in ("raise","fire","reload"):
            count=CLIP_COUNTS[clip]
            self.assertEqual(frame_phase(clip,0,count),0.)
            self.assertEqual(frame_phase(clip,count-1,count),1.)
        self.assertEqual(carry_amount("raise",0),1.)
        self.assertEqual(carry_amount("raise",1),0.)
        self.assertGreater(carry_amount("raise",.25),carry_amount("raise",.75))
        for clip in ("carry_idle","carry_walk","carry_run"):
            self.assertEqual(carry_amount(clip,.5),1.)

    def test_tactical_motion(self):
        self.assertGreater(body("run",0)[1],body("walk",0)[1])
        self.assertGreater(GAITS["backpedal"][0],GAITS["run"][0])
        self.assertLess(GAITS["strafe"][2],GAITS["run"][2])
        self.assertAlmostEqual(foot("backpedal",0,0)[0],GAITS["backpedal"][1]*.5)

if __name__=="__main__":
    unittest.main()
