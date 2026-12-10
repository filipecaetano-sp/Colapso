"""Produce review-only thumbnails from verified, pinned Kenney inventory.
Never copies source meshes into the game or marks candidates as approved.
Run from repository root: blender -b --python-exit-code 1 --python tools/preview_library.py
"""
import hashlib
import json
from pathlib import Path

ROOT = Path("art/source_cache/kenney_mirror")
INVENTORY = Path("build/asset-inventory.json")
OUT = Path("build/asset-review")
# Exact filenames checked against the pinned mirror. Six per category.
SELECTION = {
    "k_furniture": ("furniture", ["bedSingle", "bathroomCabinet", "cabinetBedDrawer",
                                 "chairDesk", "cardboardBoxClosed", "sideTableDrawers"]),
    "k_industrial": ("city-industrial", ["building-a", "building-d", "building-h",
                                        "building-m", "chimney-large", "detail-tank"]),
    "k_factory": ("factory", ["box-large", "box-wide", "conveyor-bars-fence",
                              "machine-bed", "pipe-large-valve", "pipe-large-bend"]),
    "k_survival": ("survival", ["barrel", "box-large", "fence-fortified",
                                "metal-panel-screws", "tent", "workbench"]),
}

def select_models(inventory, root=ROOT):
    root = root.resolve()
    rows = {row["id"]: row for row in inventory}
    selected = []
    for kit, (folder, names) in SELECTION.items():
        row = rows[kit]
        if row.get("status") != "downloaded_unreviewed" or row.get("license") != "CC0-1.0":
            raise ValueError(f"Unverified kit: {kit}")
        if row.get("commit") != "3694c6879e487c108f55677be7dd2ca75b07cc3b":
            raise ValueError(f"Unexpected source revision: {kit}")
        files = {entry["path"]: entry for entry in row["files"]}
        for name in names:
            rel = f"3d/{folder}/{name}.glb"
            entry = files[rel]
            path = (root / rel).resolve()
            if not path.is_relative_to(root) or not path.is_file():
                raise ValueError(f"Invalid source path: {rel}")
            if hashlib.sha256(path.read_bytes()).hexdigest() != entry["sha256"]:
                raise ValueError(f"Source hash mismatch: {rel}")
            selected.append({"id": f"{kit}__{name}", "kit": kit, "path": rel,
                             "sha256": entry["sha256"], "license": row["license"],
                             "source_commit": row["commit"], "status": "review_pending"})
    return selected

def render_candidate(row):
    import bpy
    from mathutils import Vector, Matrix

    # Reset each import, including all material and image data from the last one.
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 24
    scene.cycles.use_denoising = True
    scene.cycles.denoiser = "OPENIMAGEDENOISE"
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.resolution_percentage = 100
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.world = bpy.data.worlds.new("Review ambient")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    bg.inputs[0].default_value = (0.28, 0.32, 0.40, 1)
    bg.inputs[1].default_value = 0.35
    bpy.ops.import_scene.gltf(filepath=str((ROOT / row["path"]).resolve()))
    bpy.context.view_layer.update()
    meshes = [o for o in scene.objects if o.type == "MESH"]
    if not meshes:
        raise ValueError(f"No meshes: {row['id']}")
    points = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    lo = Vector(tuple(min(p[i] for p in points) for i in range(3)))
    hi = Vector(tuple(max(p[i] for p in points) for i in range(3)))
    dims = hi - lo
    if max(dims) <= 1e-5:
        raise ValueError(f"Degenerate bounds: {row['id']}")
    # Normalize for a legible comparison only; preserve native dimensions in metadata.
    # Never use this preview scale as a gameplay footprint.
    factor = 2.0 / max(dims)
    origin = Vector(((lo.x + hi.x)/2, (lo.y + hi.y)/2, lo.z))
    matrix = Matrix.Scale(factor, 4) @ Matrix.Translation(-origin)
    original = [o.matrix_world.copy() for o in meshes]
    for obj, world in zip(meshes, original):
        obj.parent = None
        obj.matrix_world = matrix @ world
    for obj in list(scene.objects):
        if obj.type != "MESH":
            bpy.data.objects.remove(obj, do_unlink=True)
    center = Vector((0, 0, dims.z * factor / 2))
    # Same direction as art/render_lab.py (not an isometric approximation).
    angle = Vector((0, -8, 22)).normalized()
    bpy.ops.object.camera_add(location=center + angle * 22)
    cam = bpy.context.object
    cam.rotation_euler = (center-cam.location).to_track_quat("-Z", "Y").to_euler()
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 3.4
    scene.camera = cam
    for pos, energy, size, color in [
        ((-3, -4, 7), 850, 5, (1.0, .91, .8)),
        ((4, 2, 5), 420, 4, (.72, .83, 1.0)),
    ]:
        bpy.ops.object.light_add(type="AREA", location=pos)
        light = bpy.context.object
        light.rotation_euler = (center-light.location).to_track_quat("-Z", "Y").to_euler()
        light.data.energy = energy
        light.data.size = size
        light.data.color = color
    path = OUT / (row["id"] + ".png")
    scene.render.filepath = str(path.resolve())
    bpy.ops.render.render(write_still=True)
    if not path.is_file() or not path.stat().st_size:
        raise RuntimeError(f"Missing render: {path}")
    row.update(native_bounds=[round(float(v), 6) for v in dims],
               review_scale=round(factor, 6), meshes=len(meshes), preview=path.name)
    print("PASS candidate preview", row["id"], flush=True)

def main():
    rows = select_models(json.loads(INVENTORY.read_text()))
    OUT.mkdir(parents=True, exist_ok=True)
    for row in rows:
        render_candidate(row)
    (OUT / "review.json").write_text(json.dumps({"schema": 1, "candidates": rows}, indent=2))
    print("PASS rendered", len(rows), "unapproved candidates", flush=True)

if __name__ == "__main__":
    main()
