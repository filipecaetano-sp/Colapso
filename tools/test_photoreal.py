"""Offline contract regression tests for API map metadata, no network."""
import unittest
from import_photoreal import map_entry
class MetadataTests(unittest.TestCase):
    def test_official_diffuse(self):
        entry={"url":"https://dl.polyhaven.org/example.jpg","md5":"abc","size":10}
        self.assertEqual(map_entry({"Diffuse":{"2k":{"jpg":entry}}},"diff","2k"),entry)
    def test_aliases(self):
        entry={"url":"https://dl.polyhaven.org/example.png"}
        for name in ("diff","diffuse","Color","Base Colour","ALBEDO"):
            self.assertEqual(map_entry({name:{"2k":{"png":entry}}},"diff","2k"),entry)
    def test_ao(self):
        entry={"url":"https://dl.polyhaven.org/ao.png"}
        self.assertEqual(map_entry({"AO":{"1k":{"png":entry}}},"ao","1k"),entry)
    def test_missing_is_explicit(self):
        with self.assertRaisesRegex(ValueError,"API keys"):
            map_entry({"Rough":{"2k":{"jpg":{"url":"bad"}}}},"diff","2k")
    def test_no_upscale(self):
        with self.assertRaises(ValueError):
            map_entry({"Diffuse":{"1k":{"jpg":{"url":"low"}}}},"diff","2k")
if __name__=="__main__": unittest.main()
