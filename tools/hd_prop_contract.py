"""Validate the exact conversation-produced PNG pack before expensive rendering."""
import hashlib,json,zipfile
from pathlib import Path

PACK=Path("colapso_hd_props.zip")
SHA256="f5990cdd4aa8b641c144b326789892b319391dcfe4d187989a99731428a79248"
REVISION="colapso_hd_props_v1"
ROOMS=("reception","triage","pharmacy","security","generators","ward","laboratory")
NAMES={
"reception":("desk","bench","kiosk","brochures","planter","luggage_cart","waste_bin","sign"),
"triage":("stretcher","screen","crash_cart","iv_stand","monitor","cabinet","desk","oxygen_cart"),
"pharmacy":("shelves","counter","drug_cabinet","cart","fridge","crates","sink","pallet"),
"security":("desk","locker","crate","shield_rack","surveillance","barricade","cage","inspection"),
"generators":("generator","console","breaker","workbench","spool","fuel","cart","pump"),
"ward":("bed","nightstand","wheelchair","screen","iv_stand","shelves","chair","cart"),
"laboratory":("workstation","specimen","cart","microscope","freezer","chemicals","autoclave","analyzer"),
}

def validate_pack(path=PACK,expected=SHA256):
    assert path.is_file(),"Missing "+str(path)
    assert hashlib.sha256(path.read_bytes()).hexdigest()==expected,"Incorrect HD source archive checksum"
    with zipfile.ZipFile(path) as z:
        assert z.testzip() is None,"Damaged PNG archive"
        manifest=json.loads(z.read("manifest.json"))
        assert manifest["schema"]==1 and manifest["revision"]==REVISION
        expected_ids={room+"_"+name for room,names in NAMES.items() for name in names}
        records={a["id"]:a for a in manifest["assets"]}
        assert len(manifest["assets"])==len(records)==56 and set(records)==expected_ids
        assert set(z.namelist())=={"manifest.json"}|{"sprites/"+name+".png" for name in expected_ids}
        for name,rec in records.items():
            assert rec["file"]=="sprites/"+name+".png"
            assert rec["room"] in ROOMS and name.startswith(rec["room"]+"_")
            assert len(rec["size"])==2 and all(type(v) is int and 100<=v<=600 for v in rec["size"])
            assert len(rec["footprint"])==2 and all(.35<=float(v)<=4 for v in rec["footprint"])
            assert hashlib.sha256(z.read(rec["file"])).hexdigest()==rec["sha256"]
            assert z.read(rec["file"]).startswith(b"\x89PNG\r\n\x1a\n")
    return records

if __name__=="__main__":
    validate_pack()
    print("PASS exact 56 HD source sprites and archive integrity")
