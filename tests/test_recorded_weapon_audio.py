import array,io,math,tempfile,unittest,wave
from pathlib import Path
from tools.recorded_weapon_audio import classify,decode_pcm,write_variants,RATE

class RecordedWeaponAudioTests(unittest.TestCase):
    def test_real_archive_members(self):
        self.assertEqual(classify("sounds/cz.wav"),"pistol")
        self.assertEqual(classify("sounds/sks.wav"),"shot")
        self.assertEqual(classify("sounds/mosin.wav"),"shot")
        self.assertEqual(classify("sounds/shotty.wav"),"shotgun")
    def test_wave_decode_stereo_resample_and_transient_crop(self):
        stream=io.BytesIO()
        with wave.open(stream,"wb") as f:
            f.setnchannels(2);f.setsampwidth(2);f.setframerate(22050)
            data=array.array("h")
            for i in range(22050):
                value=int(24000*math.sin(i*.3)) if 5000<i<5500 else 0
                data.extend([value,value//2])
            f.writeframes(data.tobytes())
        samples=decode_pcm(stream.getvalue())
        self.assertEqual(len(samples),RATE)
        self.assertGreater(max(samples),10000)
        with tempfile.TemporaryDirectory() as tmp:
            result=write_variants(samples,Path(tmp),"pistol")
            self.assertGreaterEqual(len(result),1)
            with wave.open(str(Path(tmp)/result[0]["file"])) as clip:
                self.assertEqual((clip.getnchannels(),clip.getsampwidth(),clip.getframerate()),(1,2,RATE))
