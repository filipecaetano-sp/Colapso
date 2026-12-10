import importlib.util, unittest, tempfile, zipfile
from pathlib import Path
spec=importlib.util.spec_from_file_location("asset_library","tools/asset_library.py")
m=importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
class AssetLibrary(unittest.TestCase):
    def test_paths(self):
        self.assertEqual(m.safe_relative("textures/a.jpg"),Path("textures/a.jpg"))
        for x in ("../a","/tmp/a","C:/x","textures/%2e%2e/a"):
            with self.assertRaises(ValueError): m.safe_relative(x)
    def test_catalog(self):
        ids=[x["id"] for x in m.CAT["packs"]+m.CAT["production"]]
        self.assertEqual(len(ids),len(set(ids)))
        self.assertEqual(len(m.CAT["packs"]),12)
        self.assertTrue(all(x["license"]=="CC0-1.0" for x in m.CAT["production"]))
    def test_zip_traversal(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"bad.zip"
            with zipfile.ZipFile(p,"w") as z:z.writestr("../escape","bad")
            with self.assertRaises(ValueError):m.safe_extract(p,Path(d)/"out")
if __name__=="__main__": unittest.main()
