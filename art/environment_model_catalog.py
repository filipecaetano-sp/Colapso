"""Original environment mesh families; metres, same projection as the campaign."""
REVISION="environment_mesh_v1"
PIXELS_PER_METRE=1600/15.8
SIZE=512
VARIANTS=3
# Each model has a canonical footprint. The placement pipeline fits to the
# authored footprint without modifying physics or navigation.
FAMILIES={
    "reception_desk":(3.35,.92),
    "waiting_bench":(1.95,.73),
    "wheelchair":(.92,1.12),
    "cabinet":(1.48,.80),
    "crate":(1.06,.78),
    "cart":(.82,.68),
    "bed":(1.22,2.12),
    "shelves":(1.62,.82),
    "triage_desk":(2.14,.84),
    "dispensing_counter":(2.48,.92),
    "security_desk":(1.82,.88),
    "generator":(1.72,1.36),
    "control_console":(1.82,.88),
    "research_station":(2.0,.98),
    "evidence_terminal":(1.56,.86),
}
PREFIXES=(
    ("reception desk","reception_desk"),("waiting bench","waiting_bench"),
    ("wheelchair","wheelchair"),("armory metal cabinet","cabinet"),
    ("medical cabinet","cabinet"),("specimen storage cabinet","cabinet"),
    ("supply cabinet","shelves"),("pharmacy storage shelves","shelves"),
    ("supply crate","crate"),("medical crate","crate"),
    ("emergency cart","cart"),("medical supply trolley","cart"),("pharmacy medical cart","cart"),
    ("ward bed","bed"),("triage stretcher","bed"),
    ("triage metal desk","triage_desk"),("pharmacy dispensing counter","dispensing_counter"),
    ("security control desk","security_desk"),("industrial generator","generator"),
    ("generator control console","control_console"),("research workstation","research_station"),
    ("evidence terminal","evidence_terminal"),
)
def family_for(name):
    name=name.lower()
    return next((family for prefix,family in PREFIXES if name.startswith(prefix)),None)
