"""World-space photographic PBR for offline macro-map baking only."""
import json
from pathlib import Path
import bpy
SOURCE=Path.cwd()/"art/source_cache"
LOCK=json.loads((SOURCE/"macro_materials_lock.json").read_text())["materials"]
USED=set()

def apply(material,asset,mix=0.82,brightness=0.72,bump_strength=0.45):
    entry=LOCK[asset]
    assert entry["license"]=="CC0-1.0"
    nodes=material.node_tree.nodes
    links=material.node_tree.links
    shader=nodes.get("Principled BSDF")
    position=nodes.new("ShaderNodeNewGeometry")
    mapping=nodes.new("ShaderNodeVectorMath")
    mapping.operation="SCALE"
    mapping.inputs[3].default_value=float(entry["scale"])
    links.new(position.outputs["Position"],mapping.inputs[0])
    def texture(key,noncolor=False):
        node=nodes.new("ShaderNodeTexImage")
        node.label=entry["source_id"]+" "+key
        node.image=bpy.data.images.load(str(SOURCE/entry["maps"][key]),check_existing=True)
        if noncolor:
            node.image.colorspace_settings.name="Non-Color"
        node.projection="BOX"
        node.projection_blend=.18
        links.new(mapping.outputs["Vector"],node.inputs["Vector"])
        return node
    color=texture("color")
    rough=texture("roughness",True)
    height=texture("height",True)
    tint=nodes.new("ShaderNodeMixRGB")
    tint.blend_type="MULTIPLY"
    tint.inputs[0].default_value=1.0
    tint.inputs[2].default_value=(brightness,brightness,brightness,1)
    links.new(color.outputs["Color"],tint.inputs[1])
    blend=nodes.new("ShaderNodeMixRGB")
    blend.inputs[0].default_value=mix
    base=shader.inputs["Base Color"]
    if base.is_linked:
        links.new(base.links[0].from_socket,blend.inputs[1])
    else:
        blend.inputs[1].default_value=base.default_value
    links.new(tint.outputs[0],blend.inputs[2])
    links.new(blend.outputs[0],base)
    links.new(rough.outputs["Color"],shader.inputs["Roughness"])
    bump=nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value=bump_strength
    bump.inputs["Distance"].default_value=.028
    if shader.inputs["Normal"].is_linked:
        links.new(shader.inputs["Normal"].links[0].from_socket,bump.inputs["Normal"])
    links.new(height.outputs["Color"],bump.inputs["Height"])
    links.new(bump.outputs["Normal"],shader.inputs["Normal"])
    if "metalness" in entry["maps"]:
        metal=texture("metalness",True)
        links.new(metal.outputs["Color"],shader.inputs["Metallic"])
    USED.add(asset)
    print("PASS linked PBR",entry["source_id"],"to",material.name,flush=True)

def provenance():
    assert USED==set(LOCK),"All approved macro materials must be linked to the render"
    return {"schema":1,"materials":{key:LOCK[key] for key in sorted(USED)}}
