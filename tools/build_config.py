"""Read the native Godot version once; never infer it from an APK filename."""
from pathlib import Path
import re
import sys

ROOT=Path(__file__).resolve().parents[1]

def read_config(root=ROOT):
    project=(root/"project.godot").read_text()
    preset=(root/"export_presets.cfg").read_text()
    def field(text,pattern):
        match=re.search(pattern,text,re.M)
        if not match:
            raise ValueError("Missing build configuration: "+pattern)
        return match.group(1)
    version=field(project,r'^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$')
    name=field(preset,r'^version/name="([^"]+)"$')
    code=field(preset,r'^version/code=([1-9][0-9]*)$')
    apk=field(preset,r'^export_path="([^"]+)"$')
    if name!=version or apk!=f"build/Colapso-{version}.apk":
        raise ValueError(f"Version mismatch: project={version}, preset={name}, export={apk}")
    return {"COLAPSO_VERSION":version,"COLAPSO_VERSION_CODE":code,
            "COLAPSO_APK":apk,"COLAPSO_ARTIFACT_PREFIX":"COLAPSO-"+version}

if __name__=="__main__":
    config=read_config()
    if len(sys.argv)==2 and sys.argv[1]=="--github-env":
        for key,value in config.items():
            print(f"{key}={value}")
    else:
        raise SystemExit("Usage: build_config.py --github-env")
