import math
import unittest
from art.enemy_gait import GAITS, ANKLE_GROUND, foot_target, leg_angles, reconstruct, hand_target

class EnemyGaitTests(unittest.TestCase):
    def test_all_frames_reachable_and_grounded(self):
        for clip, (stride,duties,lifts,pelvis) in GAITS.items():
            for leg in (0,1):
                for frame in range(240):
                    y,z,stance=foot_target(clip,frame/240,leg)
                    hip,knee,ankle=leg_angles(y,z-pelvis)
                    yy,zz=reconstruct(hip,knee)
                    self.assertAlmostEqual(yy,y,places=6)
                    self.assertAlmostEqual(zz,z-pelvis,places=6)
                    self.assertAlmostEqual(hip+knee+ankle,0,places=6)
                    self.assertGreaterEqual(z,ANKLE_GROUND)
                    if stance:
                        self.assertEqual(z,ANKLE_GROUND)
    def test_planted_foot_matches_root_travel(self):
        for clip,(stride,duties,lifts,pelvis) in GAITS.items():
            for leg in (0,1):
                p=(.12-leg*.5)%1
                a,_,_=foot_target(clip,p,leg)
                b,_,_=foot_target(clip,p+.01,leg)
                self.assertAlmostEqual(b-a,stride*.01,places=6)
    def test_asymmetric_and_heavy_gaits(self):
        self.assertGreater(GAITS["limp"][2][0],GAITS["limp"][2][1]*4)
        self.assertGreater(GAITS["drag"][1][1],.85)
        self.assertLess(GAITS["brute_walk"][2][0],GAITS["walk"][2][0])
        self.assertLess(GAITS["brute_walk"][0],GAITS["walk"][0])
    def test_hand_cycle_and_alternating_support(self):
        for i in range(100):
            p=i/100
            left=hand_target(p,-1,True)
            right=hand_target(p,1,True)
            self.assertGreaterEqual(left[1],.08)
            self.assertGreaterEqual(right[1],.08)
            self.assertTrue(min(left[1],right[1])<=.080001)
            for a,b in zip(left,hand_target(p+1,-1,True)):
                self.assertAlmostEqual(a,b,places=6)

if __name__=="__main__":
    unittest.main()
