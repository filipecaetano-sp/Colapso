import json,unittest,zipfile,io
from PIL import Image
from tools.scene_composition import (wall_union,intersects,split_wall,layout,validate_layout,make_sprite,SPEC,ROOMS,PACK,validate_pack,PIVOT)
from tools.hd_prop_contract import NAMES

class SceneCompositionCases(unittest.TestCase):
    def test_union_eliminates_crossing_and_touching_segments(self):
        raw=[(0,0,100,20),(40,-30,60,60),(60,0,150,20)]
        out=wall_union(raw)
        self.assertTrue(all(not intersects(a,b) for i,a in enumerate(out) for b in out[i+1:]))
        self.assertEqual(sum((r-x)*(t-y) for x,y,r,t in out),4400)
        self.assertTrue(all(not intersects(a,b) for i,a in enumerate(split_wall((0,0,999,20))) for b in split_wall((0,0,999,20))[i+1:]))
    def test_every_source_has_explicit_contact_pivot_and_theme(self):
        specs=json.loads(SPEC.read_text())["rooms"]
        for room in ROOMS:
            self.assertEqual(len(specs[room]["zones"]),6)
            self.assertEqual({x for zone in specs[room]["zones"] for x in zone[1:]},set(NAMES[room]))
            self.assertTrue(set(NAMES[room])<=set(PIVOT))
    def test_actual_pack_layout_in_all_seven_sectors(self):
        if not PACK.exists():self.skipTest("source archive not uploaded")
        records=validate_pack();sprites={}
        with zipfile.ZipFile(PACK) as z:
            for key,rec in records.items():
                with Image.open(io.BytesIO(z.read(rec["file"]))) as im:sprites[key]=im.copy()
        specs=json.loads(SPEC.read_text())["rooms"]
        # Stress representative protected portals near bays and walls.
        for room in ROOMS:
            m={"room_id":room,"size":[4800,3120],"spawn":[2400,2740],"portals":[{"point":p} for p in [[850,610],[3800,610],[2400,650],[700,1500],[4150,1550],[2380,1560],[900,2450],[3900,2450],[1900,2200],[2900,2700]]],
               "objects":[{"id":"exit","name":"Sealed service door","kind":"static","anchor":[2400,150],"polygon":[[2310,134],[2490,134],[2490,166],[2310,166]],"crop_origin":[2310,90],"image_size":[180,90],"path":"res://art/test.png"}]}
            entries,walls,placed,skipped,assets=layout(m,room,specs[room],records,sprites)
            m["objects"]=entries
            self.assertGreater(validate_layout(m),16900)
            self.assertTrue(all(p["hd_asset"].startswith(room+"_") for p in placed))

    def test_architecture_union_and_light_blocking(self):
        from tools.architecture_finish import merge_segments,visual_wall,occluded_pool,grade_sprite
        self.assertEqual(merge_segments([(0,0,100,20),(100,0,200,20)]),[(0,0,200,20)])
        self.assertEqual(visual_wall((0,30,100,60)),(0,6,100,60))
        # Sample aligned positions with and without an opaque wall.
        wall=[(250,0,274,400)]
        blocked=occluded_pool((640,400),(140,200),(400,190),240,wall)
        clear=occluded_pool((640,400),(140,200),(400,190),240,[])
        self.assertGreater(clear.getpixel((45,25)),40)
        self.assertLess(blocked.getpixel((45,25)),8)
        self.assertGreater(blocked.getpixel((20,25)),100)
        image=Image.new("RGBA",(32,32),(180,180,180,190))
        dark,l0=grade_sprite(image,.4,0)
        bright,l3=grade_sprite(image,.4,255)
        self.assertEqual((l0,l3),(0,3))
        self.assertEqual(dark.getpixel((0,0))[3],190)
        self.assertGreater(bright.getpixel((0,0))[0],dark.getpixel((0,0))[0])

    def test_distinct_architecture_materials_and_larger_assets(self):
        specs=json.loads(SPEC.read_text())["rooms"]
        self.assertEqual(len({x["layout"] for x in specs.values()}),7)
        self.assertEqual(len({x["material"] for x in specs.values()}),7)
        self.assertEqual(len({json.dumps(x["walls"]) for x in specs.values()}),7)
        sprite=Image.new("RGBA",(230,450),(100,100,100,255))
        result,pivot,foot=make_sprite(sprite,{"footprint":[.55,.55]},"iv_stand")
        self.assertGreaterEqual(result.width,90)
        self.assertAlmostEqual(result.width/result.height,230/450,delta=.01)
