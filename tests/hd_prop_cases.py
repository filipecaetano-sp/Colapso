import unittest,copy
from PIL import Image,ImageDraw
from tools.hd_prop_pipeline import fitted,free_at,nav_ok,reachable,original_digest,MAPPING,NAMES
from tools.hd_prop_contract import PACK,validate_pack
from tools.environment_foundry import geometry_digest

class HDPropCases(unittest.TestCase):
    def test_all_seven_sets(self):
        self.assertEqual(set(MAPPING),set(NAMES))
        self.assertEqual(sum(len(v) for v in NAMES.values()),56)
        for room,mapping in MAPPING.items():self.assertTrue(set(mapping.values())<=set(NAMES[room]))
        if PACK.exists():self.assertEqual(len(validate_pack()),56)
    def test_fit_preserves_aspect(self):
        im=Image.new("RGBA",(400,480))
        ImageDraw.Draw(im).rectangle((10,10,390,470),fill=(120,130,140,255))
        fitted_im,offset=fitted(im,(120,90))
        self.assertAlmostEqual(fitted_im.width/fitted_im.height,400/480,delta=.02)
        self.assertLess(offset[0],0)
        self.assertLess(offset[1],0)
    def test_placement_protects_paths(self):
        m={"size":[4800,3120],"spawn":[2400,2740],"portals":[{"point":[800,700]}],
           "chunks":[],"objects":[{"id":"base","kind":"static","anchor":[600,600],"polygon":[[550,550],[650,550],[650,650],[550,650]],"path":"base","crop_origin":[550,550]}]}
        self.assertFalse(free_at(800,700,80,80,m))
        self.assertFalse(free_at(2400,1500,80,80,m))
        self.assertFalse(free_at(690,600,80,80,m))
        self.assertTrue(free_at(1200,1000,80,80,m))
        before=len(reachable(m["objects"],m["spawn"]))
        self.assertTrue(nav_ok(m,before))
        digest=geometry_digest(m)
        n=copy.deepcopy(m)
        n["objects"][0].update(path="hd",crop_origin=[500,500],image_size=[90,150],hd_asset="example",hd_source_sha256="123")
        n["objects"].append({"hd_added":True,"polygon":[[1160,960],[1240,960],[1240,1040],[1160,1040]]})
        self.assertEqual(original_digest(n),digest)
        self.assertTrue(nav_ok(n,before))
