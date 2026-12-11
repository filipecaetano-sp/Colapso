import math
import unittest
import sys
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"art"))
from operator_pose_v2 import GAITS,foot,joint_angles,body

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
    def test_tactical_motion(self):
        self.assertGreater(body("run",0)[1],body("walk",0)[1])
        self.assertGreater(GAITS["backpedal"][0],GAITS["run"][0])
        self.assertLess(GAITS["strafe"][2],GAITS["run"][2])
        self.assertAlmostEqual(foot("backpedal",0,0)[0],GAITS["backpedal"][1]*.5)

if __name__=="__main__":
    unittest.main()
