import copy, json, unittest
from pathlib import Path
from PIL import Image, ImageDraw
from tools.environment_foundry import (accessory,finish_prop,safe_point,geometry_digest,
                                       changed_fraction,floor_detail,ROOMS,CATALOG,W,H)
class EnvironmentCases(unittest.TestCase):
    def test_library_is_deterministic_and_families_differ(self):
        catalog=json.loads(CATALOG.read_text())
        self.assertEqual(set(catalog["sectors"]),set(ROOMS))
        fingerprints=set()
        for spec in catalog["sectors"].values():
            for name in spec["types"]:
                a=accessory(name,spec["palette"],0)
                b=accessory(name,spec["palette"],0)
                self.assertEqual(a.tobytes(),b.tobytes())
                self.assertIsNotNone(a.getchannel("A").getbbox())
                self.assertLess(a.getchannel("A").getbbox()[2],a.width)
                fingerprints.add(a.tobytes())
        self.assertGreaterEqual(len(fingerprints),20)
    def test_finish_preserves_original_alpha_and_has_visible_variants(self):
        source=Image.new("RGBA",(88,72))
        ImageDraw.Draw(source).rectangle((5,6,75,65),fill=(100,110,120,230))
        result=[finish_prop(source,"olive",i) for i in range(3)]
        for im in result:
            self.assertEqual(source.size,im.size)
            self.assertEqual(source.getchannel("A").tobytes(),im.getchannel("A").tobytes())
        self.assertNotEqual(result[0].tobytes(),result[2].tobytes())
    def test_geometry_and_protection(self):
        m={"size":[W,H],"spawn":[2400,2740],"portals":[{"point":[700,700]}],
           "objects":[{"polygon":[[500,500],[600,500],[600,600],[500,600]],"path":"a","id":"a","anchor":[550,550]}],
           "chunks":[{"rect":[0,0,800,780],"path":"floor"}]}
        d=geometry_digest(m)
        n=copy.deepcopy(m)
        n["objects"][0].update(path="b",environment_variant=1,environment_base_path="a")
        self.assertEqual(geometry_digest(n),d)
        n["objects"][0]["anchor"][0]+=1
        self.assertNotEqual(geometry_digest(n),d)
        self.assertFalse(safe_point((590,590),[(500,500,600,600)],[],30))
        self.assertFalse(safe_point((740,740),[],[[700,700]],30))
        self.assertTrue(safe_point((1000,1000),[(500,500,600,600)],[[700,700]],30))
    def test_baked_clutter_and_native_pixels(self):
        spec=json.loads(CATALOG.read_text())["sectors"]["security"]
        before=Image.new("RGBA",(W,H),(85,95,94,255))
        after=before.copy()
        m={"objects":[],"spawn":[2400,2740],"portals":[{"point":[800,600]}]}
        placements,labels=floor_detail(after,m,spec,"security")
        self.assertGreaterEqual(len(placements),35)
        self.assertGreater(changed_fraction(before,after,8),.002)
        self.assertEqual(before.size,after.size)
        self.assertTrue(all(safe_point(p[:2],[],[m["spawn"],[2400,150],[800,600]],30) for p in placements))

    def test_model_families_and_footprint_fit(self):
        from tools.prop_model_pipeline import fit_model, FAMILIES, PIXELS_PER_METRE, SIZE, family_for
        self.assertEqual(len(FAMILIES),15)
        self.assertEqual(family_for("Ward bed 3"),"bed")
        self.assertEqual(family_for("Industrial generator 2"),"generator")
        self.assertEqual(family_for("Evidence terminal"),"evidence_terminal")
        self.assertIsNone(family_for("Sealed service door"))
        self.assertIsNone(family_for("North wall left"))
        image=Image.new("RGBA",(SIZE,SIZE))
        ImageDraw.Draw(image).rectangle((185,180,327,290),fill=(130,135,130,255))
        record={"family":"bed","footprint":list(FAMILIES["bed"]),"origin":[SIZE/2,SIZE/2]}
        w,d=record["footprint"]
        fitted,offset=fit_model(image,record,(w*PIXELS_PER_METRE,d*PIXELS_PER_METRE*22/(8**2+22**2)**.5))
        self.assertEqual(fitted.size,(147,115))
        self.assertEqual(offset,[-73.,-78.])
        self.assertIsNotNone(fitted.getchannel("A").getbbox())

    def test_mesh_visual_metadata_does_not_change_physical_digest(self):
        m={"size":[W,H],"spawn":[2400,2740],"portals":[],
           "objects":[{"polygon":[[0,0],[50,0],[50,50],[0,50]],"path":"a","id":"a","anchor":[25,25],"mass":9,"kind":"movable","crop_origin":[0,0],"image_size":[50,50]}],
           "chunks":[{"rect":[0,0,800,780],"path":"floor"}]}
        n=copy.deepcopy(m)
        n["objects"][0].update(path="b",crop_origin=[-5,-10],image_size=[60,70],model_base_path="a",model_family="cart",model_variant=2)
        self.assertEqual(geometry_digest(m),geometry_digest(n))
        n["objects"][0]["mass"]=10
        self.assertNotEqual(geometry_digest(m),geometry_digest(n))
