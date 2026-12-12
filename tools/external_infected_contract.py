"""Pinned external sprite candidate handoff. Never replace validated art with a failed or unrelated run."""
import argparse,json,re,subprocess
from pathlib import Path
LOCK=Path("art/infected_source_lock.json")
ROOT=Path("art/infected_generated")
FAMILIES={"common","runner","brute","limper","dragger","crawler"}

def read_lock():
    lock=json.loads(LOCK.read_text())
    assert lock["schema"]==1 and lock["revision"]=="vinish_zombies_ccby4_v1"
    assert lock["repository"]=="filipecaetano-sp/Colapso"
    assert lock["workflow"]==".github/workflows/external-zombies.yml"
    assert type(lock["run_id"]) is int and lock["run_id"]>0
    assert re.fullmatch("[a-f0-9]{40}",lock["head_sha"])
    assert lock["artifact"]=="validated-external-infected-candidate"
    assert lock["license"]=="CC-BY-4.0"
    return lock

def validate_run(lock,run):
    assert run["id"]==lock["run_id"] and run["head_sha"]==lock["head_sha"],"Incorrect external build"
    assert run["head_branch"]=="main" and run["path"]==lock["workflow"]
    assert run["head_repository"]["full_name"]==lock["repository"]
    if run["status"]!="completed":return False
    assert run["conclusion"]=="success","External model conversion did not pass"
    return True

def api(path):
    return json.loads(subprocess.check_output(["gh","api",path],text=True,timeout=30))

def gate(output,event,event_path=None):
    lock=read_lock()
    if event=="workflow_run":
        source=json.loads(Path(event_path).read_text())["workflow_run"]
        if source["id"]!=lock["run_id"]:
            with open(output,"a") as f:f.write("ready=false\n")
            print("Ignore unrelated external art run")
            return
    run=api(f'repos/{lock["repository"]}/actions/runs/{lock["run_id"]}')
    if not validate_run(lock,run):
        with open(output,"a") as f:f.write("ready=false\n")
        print("External conversion not complete; Android build deliberately skipped")
        return
    artifacts=api(f'repos/{lock["repository"]}/actions/runs/{lock["run_id"]}/artifacts')["artifacts"]
    match=[x for x in artifacts if x["name"]==lock["artifact"] and not x["expired"] and x["size_in_bytes"]>0]
    assert len(match)==1,"Missing validated external atlas artifact"
    with open(output,"a") as f:
        f.write(f'ready=true\nrun_id={lock["run_id"]}\n')
    print("PASS pinned external art run and validated candidate artifact")

def validate_manifest(manifest,lock):
    assert manifest["source_revision"]==lock["revision"]
    assert manifest["source_license"]==lock["license"]
    assert manifest["schema"]==2 and manifest["actor"]=="quarantine_infected_v4"
    assert set(manifest["families"])==FAMILIES
    assert set(manifest["source_models"])==FAMILIES
    gains=manifest["family_framing_scales"]
    assert set(gains)==FAMILIES and all(.35<v<=1.0 for v in gains.values())
    for source in manifest["source_models"].values():
        assert re.fullmatch("[a-f0-9]{64}",source["sha256"])
    assert len(manifest["directions"])==48 and len(manifest["clips"])==30
    assert sum(manifest["clips"].values())*48==8352

def validate_art():
    lock=read_lock()
    manifest=json.loads((ROOT/"infected.json").read_text())
    validate_manifest(manifest,lock)
    credit=(ROOT/"credits.txt").read_text()
    assert "vinish.dev" in credit and "CC BY 4.0" in credit and "Adapted" in credit
    assert len(list(ROOT.glob("*.png")))==1440
    print("PASS licensed external atlas identity, source hashes and credits")

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("--gate",nargs=3,metavar=("OUTPUT","EVENT","EVENT_PATH"))
    parser.add_argument("--check-art",action="store_true")
    args=parser.parse_args()
    if args.gate:gate(*args.gate)
    elif args.check_art:validate_art()
    else:read_lock()
