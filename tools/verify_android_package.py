#!/usr/bin/env python3
"""Fail closed on wrong metadata, incomplete native libraries, or duplicate ZIP entries."""
import argparse
import pathlib
import re
import struct
import subprocess
import zipfile
from collections import Counter
p = argparse.ArgumentParser()
p.add_argument("apk", type=pathlib.Path)
p.add_argument("--aapt", required=True)
p.add_argument("--package", required=True)
p.add_argument("--version", required=True)
p.add_argument("--code", type=int, required=True)
p.add_argument("--abi", action="append", required=True)
a = p.parse_args()
assert a.apk.is_file() and a.apk.stat().st_size > 1_000_000
badging = subprocess.check_output([a.aapt, "dump", "badging", str(a.apk)], text=True)
print(badging)
assert re.search(r"^package: name='" + re.escape(a.package) + r"' versionCode='" + str(a.code) + r"' versionName='" + re.escape(a.version) + r"'", badging, re.M), "wrong package/version"
assert re.search(r"^sdkVersion:'24'$", badging, re.M), "unexpected minimum SDK"
target = re.search(r"^targetSdkVersion:'(\d+)'", badging, re.M)
assert target and int(target[1]) >= 35, "unexpected target SDK"
# aapt badging is a summary; also inspect the real compiled manifest.
manifest = subprocess.check_output([a.aapt, "dump", "xmltree", str(a.apk), "AndroidManifest.xml"], text=True)
launcher = re.search(r"^launchable-activity: name='([^']+)'", badging, re.M)
if not launcher:
    print(manifest)
    raise AssertionError("missing MAIN/LAUNCHER activity; do not publish")
assert "android.intent.action.MAIN" in manifest and "android.intent.category.LAUNCHER" in manifest, "compiled manifest lacks launcher intent"
print("PASS launcher:", launcher[1])
native = re.search(r"^native-code: (.+)$", badging, re.M)
assert native and set(re.findall(r"'([^']+)'", native[1])) == set(a.abi), "ABI mismatch"
machine = {"armeabi-v7a":40, "arm64-v8a":183, "x86_64":62, "x86":3}
with zipfile.ZipFile(a.apk) as z:
    duplicates = [name for name, n in Counter(z.namelist()).items() if n != 1]
    assert not duplicates, f"duplicate ZIP entries: {duplicates[:10]}"
    names = set(z.namelist())
    for name in ("AndroidManifest.xml", "classes.dex", "resources.arsc"):
        assert name in names, f"missing {name}"
    assert not any(name.startswith("assets/server/") for name in names), "server-only files shipped"
    for abi in a.abi:
        libraries = sorted(name for name in names if name.startswith(f"lib/{abi}/") and name.endswith(".so"))
        assert any("godot" in name.lower() for name in libraries), f"missing engine library for {abi}"
        for name in libraries:
            with z.open(name) as lib:
                header = lib.read(64)
            assert header[:4] == b"\x7fELF" and header[5] == 1, f"invalid ELF {name}"
            assert struct.unpack_from("<H", header, 18)[0] == machine[abi], f"wrong ELF architecture {name}"
            assert header[4] == (2 if abi in ("arm64-v8a","x86_64") else 1), f"wrong ELF class {name}"
    assert z.testzip() is None, "ZIP CRC failure"
print(f"PASS Android package {a.package} {a.version} ({a.code}); ABIs {', '.join(a.abi)}")
