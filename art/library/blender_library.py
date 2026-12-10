"""Shared, scale-aware render materials and licensed external meshes."""
import bpy,json
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path.cwd()/"art/source_cache"
LOCK=json.loads((ROOT/"production_lock.json").read_text())
PROFILES=json.loads((Path.cwd()/"art/library/materials.json").read_text())["profiles"]

def material_profile(material):
    profile=next((p for p in PROFILES.values() if material.name in p["names"] and p.get("asset")),None)
    if profile is None: return
    maps=LOCK[profile["asset"]]["maps"]
    nodes=material.node_tree.nodes
    links=material.node_tree.links
    shader=nodes.get("Principled BSDF")
    coord=nodes.new("ShaderNodeTexCoord")
    mapping=nodes.new("ShaderNodeVectorMath")
    mapping.operation="SCALE"
    mapping.inputs[3].default_value=profile["scale"]
    # Geometry Position is in world units: one material scale across meshes.
    geometry=nodes.new("ShaderNodeNewGeometry")
    links.new(geometry.outputs["Position"],mapping.inputs[0])
    def texture(key,noncolor=False):
        node=nodes.new("ShaderNodeTexImage")
        node.image=bpy.data.images.load(str(ROOT/maps[key]),check_existing=True)
        if noncolor: node.image.colorspace_settings.name="Non-Color"
        node.projection="BOX"
        node.projection_blend=.25
        links.new(mapping.outputs["Vector"],node.inputs["Vector"])
        return node
    color=texture("color")
    rough=texture("roughness",True)
    height=texture("height",True)
    mix=nodes.new("ShaderNodeMixRGB")
    mix.blend_type="MIX"
    mix.inputs[0].default_value=profile["mix"]
    base=shader.inputs["Base Color"]
    if base.is_linked: links.new(base.links[0].from_socket,mix.inputs[1])
    else: mix.inputs[1].default_value=base.default_value
    links.new(color.outputs["Color"],mix.inputs[2])
    links.new(mix.outputs[0],base)
    links.new(rough.outputs["Color"],shader.inputs["Roughness"])
    bump=nodes.new("ShaderNodeBump")
    bump.inputs["Strength"].default_value=profile["bump"]
    bump.inputs["Distance"].default_value=.022
    normal=shader.inputs["Normal"]
    if normal.is_linked: links.new(normal.links[0].from_socket,bump.inputs["Normal"])
    links.new(height.outputs["Color"],bump.inputs["Height"])
    links.new(bump.outputs["Normal"],normal)

def place_model(asset_id,center,max_size):
    """Flatten the static glTF hierarchy and fit uniformly to a real footprint."""
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/LOCK[asset_id]["model"]))
    bpy.context.view_layer.update()
    imported=[o for o in bpy.data.objects if o not in before]
    meshes=[o for o in imported if o.type=="MESH"]
    if not meshes: raise RuntimeError("Imported model has no mesh")
    coords=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
    lo=Vector(tuple(min(v[i] for v in coords) for i in range(3)))
    hi=Vector(tuple(max(v[i] for v in coords) for i in range(3)))
    extent=hi-lo
    if min(extent)<=.00001: raise RuntimeError("Degenerate source model")
    factor=min(max_size[i]/extent[i] for i in range(3))
    origin=Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))
    transform=Matrix.Translation(Vector(center))@Matrix.Scale(factor,4)@Matrix.Translation(-origin)
    worlds=[o.matrix_world.copy() for o in meshes]
    for o,m in zip(meshes,worlds):
        o.parent=None
        o.matrix_world=transform@m
    for o in imported:
        if o.type!="MESH": bpy.data.objects.remove(o,do_unlink=True)
    for o in meshes:
        for modifier in list(o.modifiers):
            if modifier.type=="ARMATURE" and modifier.object is None: o.modifiers.remove(modifier)
    bpy.context.view_layer.update()
    print("PASS imported and normalized",asset_id,len(meshes),"meshes")
    return extent*factor
