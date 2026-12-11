"""Select an earlier published, signed-test candidate by release metadata."""
import json
import re
import sys
from build_config import read_config

def select(releases,version):
    current=tuple(map(int,version.split(".")))
    candidates=[]
    for release in releases:
        if release.get("draft"):
            continue
        match=re.fullmatch(r"rebuild-(\d+\.\d+\.\d+)-\d+(?:-\d+)?",release.get("tag_name",""))
        if not match:
            continue
        old=match.group(1)
        key=tuple(map(int,old.split(".")))
        if key>=current:
            continue
        for asset in release.get("assets",[]):
            if asset.get("name")!=f"Colapso-{old}.apk":
                continue
            candidates.append((key,release.get("published_at") or "",asset,old))
    if not candidates:
        raise ValueError("No earlier published COLAPSO release found")
    _,_,asset,old=max(candidates,key=lambda item:(item[0],item[1]))
    digest=asset.get("digest") or ""
    url=asset.get("browser_download_url") or ""
    if not re.fullmatch(r"sha256:[0-9a-f]{64}",digest):
        raise ValueError("Previous APK has no verified SHA-256 in GitHub metadata")
    if not url.startswith("https://github.com/filipecaetano-sp/Colapso/releases/download/"):
        raise ValueError("Unexpected previous APK URL")
    return {"version":old,"url":url,"sha256":digest[7:]}

def validate(previous,badging,config):
    match=re.search(r"package: name='com\.filipecaetano\.colapso\.rebuild' versionCode='(\d+)' versionName='([^']+)'",badging)
    if not match or match.group(2)!=previous["version"] or int(match.group(1))>=int(config["COLAPSO_VERSION_CODE"]):
        raise ValueError("Previous APK version or package identity is inconsistent")

if __name__=="__main__":
    config=read_config()
    if sys.argv[1]=="--validate":
        from pathlib import Path
        validate(json.loads(Path(sys.argv[2]).read_text()),Path(sys.argv[3]).read_text(),config)
        print("PASS previous APK package and monotonic version code")
    else:
        from pathlib import Path
        print(json.dumps(select(json.loads(Path(sys.argv[1]).read_text()),config["COLAPSO_VERSION"])))
