"""Add CC0 surface impact samples; no synthesized substitutes."""
import hashlib,json,re
from import_ambience import OUT,samples,convert
def unique(clips):
    seen=set()
    result=[]
    for source,blob in sorted(clips,key=lambda item:item[0]):
        digest=hashlib.sha256(blob).hexdigest()
        if digest not in seen:
            seen.add(digest)
            result.append((source,blob))
    return result
def main():
    manifest=OUT/"provenance.json"
    report=json.loads(manifest.read_text())
    wood_page="https://opengameart.org/content/35-wooden-crackshitsdestructions"
    surface_page="https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx"
    wood=unique(samples(wood_page))
    surfaces=unique(samples(surface_page))
    stone=[item for item in surfaces if re.search(r"stone|rock|concrete",item[0].split("#")[-1],re.I)]
    metal=[item for item in surfaces if re.search(r"metal|steel|iron",item[0].split("#")[-1],re.I)]
    for kind,page,clips in (("wood",wood_page,wood),("concrete",surface_page,stone),("metal",surface_page,metal)):
        if len(clips)<2:
            raise ValueError(f"Need two identifiable {kind} clips; candidates: {[x[0] for x in surfaces]}")
        for i,(source,blob) in enumerate(clips[:2]):
            convert(report,source,blob,f"impact_{kind}_{i}.wav",page,False)
    keys=[f"impact_{kind}_{i}.wav" for kind in ("wood","concrete","metal") for i in range(2)]
    if len({report[k]["sha256"] for k in keys})!=6:
        raise ValueError("Duplicate material impacts")
    manifest.write_text(json.dumps(report,indent=2),encoding="utf-8")
    print("PASS 0.47 six licensed material impact clips",flush=True)
if __name__=="__main__": main()
