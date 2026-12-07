"""Offline contract regression tests for API map metadata, no network."""
import unittest
import json
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch
from PIL import Image
import import_photoreal as importer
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
    def test_normal_alias(self):
        entry={"url":"normal"}
        self.assertEqual(map_entry({"nor_gl":{"2k":{"png":entry}}},"normal","2k"),entry)
    def test_normal_shading_preserves_flat_surface(self):
        base=Image.new("RGB",(8,8),(110,120,130))
        flat=Image.new("RGB",(8,8),(128,128,255))
        side=Image.new("RGB",(8,8),(255,128,128))
        out=importer.shade_normal(base,flat)
        self.assertTrue(all(abs(a-b)<=1 for a,b in zip(out.getpixel((0,0)),base.getpixel((0,0)))))
        self.assertLess(importer.shade_normal(base,side).getpixel((0,0))[0],110)
    def test_missing_is_explicit(self):
        with self.assertRaisesRegex(ValueError,"API keys"):
            map_entry({"Rough":{"2k":{"jpg":{"url":"bad"}}}},"diff","2k")
    def test_no_upscale(self):
        with self.assertRaises(ValueError):
            map_entry({"Diffuse":{"1k":{"jpg":{"url":"low"}}}},"diff","2k")
class ModelImportTests(unittest.TestCase):
    def test_external_dependencies_and_render(self):
        # The real model path must resolve percent-encoded dependency names
        # before invoking Blender; fake only network and renderer boundaries.
        data = {"buffers":[{"uri":"mesh%20data.bin"}],
                "images":[{"uri":"textures/color%20map.png"}]}
        model = {"url":"model","include":{
            "mesh%20data.bin":{"url":"mesh"},
            "textures/color%20map.png":{"url":"image"}}}
        payloads = {"model":json.dumps(data).encode(),
                    "mesh":b"mesh-data","image":b"image-data"}
        def render(args, **kwargs):
            source = Path(args[-2])
            self.assertEqual((source.parent/"mesh data.bin").read_bytes(), b"mesh-data")
            self.assertEqual((source.parent/"textures/color map.png").read_bytes(), b"image-data")
            Image.new("RGBA",(16,16),(90,80,70,255)).save(args[-1])
        with TemporaryDirectory() as tmp, patch.object(importer,"OUT",Path(tmp)), \
                patch.object(importer,"CACHE",Path(tmp)/"cache"), \
                patch.object(importer,"files",return_value={"gltf":{"2k":{"gltf":model}}}), \
                patch.object(importer,"verified",side_effect=lambda entry:payloads[entry["url"]]), \
                patch.object(importer.subprocess,"run",side_effect=render) as run:
            report={}
            importer.model(report,"test","fixture")
            run.assert_called_once()
            self.assertTrue((Path(tmp)/"render_test.png").is_file())
            self.assertEqual(report["render_test.png"]["width"],16)
            self.assertEqual(report["render_test.png"]["license"],"CC0 1.0")
            importer.model(report,"test","fixture")
            run.assert_called_once()
            cached_png=next((Path(tmp)/"cache").glob("render-*.png"))
            cached_png.write_bytes(b"corrupted")
            importer.model(report,"test","fixture")
            self.assertEqual(run.call_count,2)
            self.assertEqual(report["render_test.png"]["width"],16)

if __name__=="__main__": unittest.main()
