"""Offline regression for the actual 7z archive download contract."""
import tempfile, unittest, subprocess, shutil
from pathlib import Path
from unittest.mock import patch
import import_ambience as importer

class ArchiveTests(unittest.TestCase):
    def test_seven_zip_license_and_members(self):
        exe=shutil.which("7zz") or shutil.which("7z")
        self.assertIsNotNone(exe)
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            for index in range(4):
                (root/f"step {index}.wav").write_bytes(bytes([index+1])*64)
            (root/"README.txt").write_text("not audio")
            archive=root/"sample.7z"
            subprocess.run([exe,"a",str(archive),"*.wav","README.txt"],cwd=root,check=True,capture_output=True)
            page="https://opengameart.org/content/test"
            url="https://opengameart.org/sites/default/files/sample.7z"
            html=f'<a href="https://creativecommons.org/publicdomain/zero/1.0/">CC0</a><a href="{url}">archive</a>'.encode()
            with patch.object(importer,"get",side_effect=lambda address:html if address==page else archive.read_bytes()):
                clips=sorted(importer.samples(page))
            self.assertEqual(len(clips),4)
            for index,(source,data) in enumerate(clips):
                self.assertEqual(source,url+f"#step {index}.wav")
                self.assertEqual(data,bytes([index+1])*64)
    def test_unlicensed_archive_rejected(self):
        with patch.object(importer,"get",return_value=b"<a href='/sites/default/files/test.7z'>archive</a>"):
            with self.assertRaisesRegex(ValueError,"CC0 not verified"):
                importer.samples("https://opengameart.org/content/test")

if __name__=="__main__": unittest.main()
