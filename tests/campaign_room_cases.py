"""Exercise the real room validator against small generated fixtures before Blender."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from PIL import Image

CHECKER=Path(__file__).resolve().parents[1]/"tools"/"check_campaign_room.py"

class CampaignRoomCases(unittest.TestCase):
    def test_both_rooms_and_missing_backdrop(self):
        with tempfile.TemporaryDirectory() as temporary:
            base=Path(temporary)
            reception=base/"art/generated"
            reception.mkdir(parents=True)
            Image.new("RGB",(1600,1040),(13,16,18)).save(reception/"reception.png")
            for room in ("security","generators"):
                with self.subTest(room=room):
                    root=base/"art"/(room+"_generated")
                    root.mkdir(parents=True)
                    backdrop=root/(room+".png")
                    Image.new("RGB",(1600,1040),(100,94,80)).save(backdrop)
                    objects=[]
                    for i in range(20):
                        name=f"{room}_prop_{i:02d}.png"
                        Image.new("RGBA",(8,8),(120,80,30,255)).save(root/name)
                        objects.append({"id":f"prop_{i}","name":"Sealed service door" if i==0 else "Control console" if i==1 else f"Fixture {i}","path":f"res://art/{room}_generated/{name}","polygon":[[100,100],[110,100],[110,110],[100,110]],"anchor":[100,100],"crop_origin":[100+i*10,100],"image_size":[8,8]})
                    (root/(room+".json")).write_text(json.dumps({"schema":1,"room_id":room,"size":[1600,1040],"visual_revision":room+"_original_v1","spawn":[800,800],"objects":objects}))
                    result=subprocess.run([sys.executable,str(CHECKER),room],cwd=base,capture_output=True,text=True)
                    self.assertEqual(result.returncode,0,result.stdout+result.stderr)
                    self.assertTrue((base/"build"/(room+"-preview.png")).is_file())
                    backdrop.unlink()
                    result=subprocess.run([sys.executable,str(CHECKER),room],cwd=base,capture_output=True,text=True)
                    self.assertNotEqual(result.returncode,0,"missing backdrop must fail validation")

if __name__=="__main__":
    unittest.main()
