import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from select_previous import select,validate

def release(version,draft=False):
    return {"tag_name":f"rebuild-{version}-123-1","draft":draft,"published_at":"2026-12-11T00:00:00Z","assets":[{"name":f"Colapso-{version}.apk","digest":"sha256:"+"a"*64,"browser_download_url":f"https://github.com/filipecaetano-sp/Colapso/releases/download/rebuild-{version}-123-1/Colapso-{version}.apk"}]}

class PreviousTests(unittest.TestCase):
    def test_selects_numeric_earlier_published_release(self):
        self.assertEqual(select([release("0.0.9"),release("0.0.10"),release("0.0.11",True),release("0.0.12")],"0.0.12")["version"],"0.0.10")
    def test_invalid_digest_fails(self):
        item=release("0.0.9")
        item["assets"][0]["digest"]=None
        with self.assertRaises(ValueError):select([item],"0.0.10")
    def test_monotonic_version_code(self):
        config={"COLAPSO_VERSION_CODE":"10"}
        good="package: name='com.filipecaetano.colapso.rebuild' versionCode='9' versionName='0.0.9'"
        validate({"version":"0.0.9"},good,config)
        with self.assertRaises(ValueError):validate({"version":"0.0.9"},good.replace("Code='9'","Code='10'"),config)
