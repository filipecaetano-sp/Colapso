"""Offline tests for the authored wall-installation layout and raster output."""
import unittest
from pathlib import Path
from PIL import Image
from architectural_details import read_plans,wall_runs,decorate_room,intersects,grow
ROOT=Path(__file__).resolve().parents[1]
class ArchitectureTests(unittest.TestCase):
    def test_all_worlds(self):
        plans=read_plans((ROOT/"systems/world_plans.gd").read_text(encoding="utf-8"))
        counts=[]
        for stage,plan in enumerate(plans):
            count=0
            for index,room in enumerate(plan["rooms"]):
                x,y,w,h=room["rect"]
                for side,rect in wall_runs(room,index):
                    a,b,c,d=rect
                    self.assertTrue(x<=a and y<=b and a+c<=x+w and b+d<=y+h)
                    self.assertFalse(any(intersects(grow(rect,6),p[0]) for p in room["props"]))
                    door=room["doors"].get(side)
                    if door is not None:
                        start,end=(a,a+c) if side in ("N","S") else (b,b+d)
                        self.assertTrue(end<=door-110 or start>=door+110)
                    count+=1
            counts.append(count)
        self.assertEqual(counts,[7,8,6,4])
    def test_raster_is_deterministic_and_inside_room(self):
        plans=read_plans((ROOT/"systems/world_plans.gd").read_text(encoding="utf-8"))
        metal=Image.new("RGB",(64,64),(120,130,125))
        for stage,plan in enumerate(plans):
            for index,room in enumerate(plan["rooms"]):
                if not wall_runs(room,index):
                    continue
                _,_,w,h=room["rect"]
                base=Image.new("RGBA",(w,h),(90,90,90,255))
                a,b=base.copy(),base.copy()
                decorate_room(a,stage,room,index,metal)
                decorate_room(b,stage,room,index,metal)
                self.assertEqual(a.tobytes(),b.tobytes())
                self.assertNotEqual(a.tobytes(),base.tobytes())
                self.assertEqual(a.getchannel("A").getextrema(),(255,255))
if __name__=="__main__": unittest.main()
