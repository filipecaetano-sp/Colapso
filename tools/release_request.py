"""Explicit release marker. Source commits do not automatically export Android."""
import argparse
import json
from pathlib import Path
import re
from build_config import read_config

ROOT=Path(__file__).resolve().parents[1]
MARKER=Path(".github/release-request.json")

def validate(data,config=None):
    if not isinstance(data,dict) or set(data)!={"version","version_code","reason"}:
        raise ValueError("Release marker must contain version, version_code and reason")
    if not isinstance(data["version"],str) or not re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+",data["version"]):
        raise ValueError("Invalid release version")
    if type(data["version_code"]) is not int or data["version_code"]<=0:
        raise ValueError("Invalid Android version code")
    if not isinstance(data["reason"],str) or not data["reason"].strip():
        raise ValueError("Release reason is required")
    if config is not None and (data["version"]!=config["COLAPSO_VERSION"] or str(data["version_code"])!=config["COLAPSO_VERSION_CODE"]):
        raise ValueError("Release marker and native version differ")
    return data

def prepare(config,reason):
    return validate({"version":config["COLAPSO_VERSION"],"version_code":int(config["COLAPSO_VERSION_CODE"]),"reason":reason},config)

def main():
    parser=argparse.ArgumentParser()
    action=parser.add_mutually_exclusive_group(required=True)
    action.add_argument("--validate",action="store_true")
    action.add_argument("--check-structure",action="store_true")
    action.add_argument("--prepare",metavar="REASON")
    args=parser.parse_args()
    marker=ROOT/MARKER
    if args.prepare is not None:
        data=prepare(read_config(ROOT),args.prepare)
        marker.parent.mkdir(parents=True,exist_ok=True)
        marker.write_text(json.dumps(data,ensure_ascii=False,indent=2)+"\n",encoding="utf-8")
        print(f"Prepared release request for {data['version']}; commit it together with the native version.")
    else:
        data=validate(json.loads(marker.read_text()),read_config(ROOT) if args.validate else None)
        print("PASS explicit release request",data["version"])

if __name__=="__main__":
    main()
