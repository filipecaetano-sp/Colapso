"""Acquire six upstream GLBs; inspect binary glTF and all required animations."""
import json,hashlib,struct,urllib.request
from pathlib import Path
CAT=Path("art/external_zombie_catalog.json")
OUT=Path("art/external_zombie_sources")

def parse_glb(data):
    assert len(data)>=20
    magic,version,size=struct.unpack_from("<4sII",data)
    assert magic==b"glTF" and version==2 and size==len(data)
    count,typ=struct.unpack_from("<I4s",data,12)
    assert typ==b"JSON" and 20+count<=len(data)
    return json.loads(data[20:20+count])

def main():
    config=json.loads(CAT.read_text());OUT.mkdir(parents=True,exist_ok=True)
    report={"revision":config["revision"],"author":config["author"],"source":config["page"],"license":config["license"],"models":{}}
    for family,source in config["models"].items():
        request=urllib.request.Request(source["url"],headers={"User-Agent":"COLAPSO asset validation/1.0"})
        with urllib.request.urlopen(request,timeout=45) as response:data=response.read(24*1024*1024+1)
        assert len(data)<24*1024*1024
        gltf=parse_glb(data)
        clips={a["name"].lower():a for a in gltf.get("animations",[])}
        required={"idle","attack","hit","death",source["locomotion"].lower()}
        assert required<=clips.keys(),(family,sorted(clips))
        assert gltf.get("skins") and gltf.get("meshes")
        for key in required:assert clips[key].get("channels") and clips[key].get("samplers")
        (OUT/(family+".glb")).write_bytes(data)
        report["models"][family]={"name":source["name"],"url":source["url"],"sha256":hashlib.sha256(data).hexdigest(),"clips":sorted(clips),"meshes":len(gltf["meshes"]),"skins":len(gltf["skins"]),"copyright":gltf.get("asset",{}).get("copyright","")}
    (OUT/"provenance.json").write_text(json.dumps(report,indent=2))
    print("PASS six externally authored rigged zombie models and required animations")
if __name__=="__main__":main()
