"""Assemble independent raw family artifacts into the existing atlas contract."""
import json
from pathlib import Path
ROOT=Path("art/infected_generated")
families=("common","runner","brute","limper","dragger","crawler")
rows=[{"angle":0,"clips":{}} for _ in range(48)]
clips={};origin=None;sources={};gains={}
for family in families:
    path=ROOT/("raw_"+family+".json")
    m=json.loads(path.read_text())
    assert m["family"]==family
    sources[family]=m["source"]
    gains[family]=m["family_gain"]
    assert .35<gains[family]<=1.
    assert origin is None or origin==m["anchor"]
    origin=m["anchor"]
    assert not (set(clips)&set(m["clips"]))
    clips.update(m["clips"])
    for i,row in enumerate(m["directions"]):
        if family!="common":assert abs(rows[i]["angle"]-row["angle"])<.00001
        rows[i]["angle"]=row["angle"];rows[i]["clips"].update(row["clips"])
    path.unlink()
assert len(clips)==30 and sum(clips.values())*48==8352
manifest={"schema":2,"actor":"quarantine_infected_v4","source_revision":"vinish_zombies_ccby4_v1","source_models":sources,
          "source_license":"CC-BY-4.0","family_framing_scales":gains,"families":list(families),"size":320,"anchor":origin,
          "scale":round((1600/15.8)/(320/3.45),6),"clips":clips,"directions":rows}
(ROOT/"raw.json").write_text(json.dumps(manifest,indent=2))
(ROOT/"credits.txt").write_text("Zombie Walker, Runner, Brute, Nurse, Worker and Crawler by vinish.dev (https://vinish.dev/free-3d-models/zombies), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Adapted to fixed-camera sprite atlases, lighting and animation sampling.\n")
print("PASS candidate six external families, exact 48-direction animation contract")
