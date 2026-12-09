"""Fail early if the selected official Blender cannot denoise a CPU Cycles render."""
import bpy
from pathlib import Path

scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 4
scene.cycles.use_denoising = True
scene.cycles.denoiser = "OPENIMAGEDENOISE"
scene.render.resolution_x = 64
scene.render.resolution_y = 64
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = "/tmp/colapso-cycles-preflight.png"
# Factory startup includes a cube, camera and light.
assert scene.camera is not None
bpy.ops.render.render(write_still=True)
p = Path(scene.render.filepath)
assert p.is_file() and p.stat().st_size > 100
print("PASS Cycles CPU OpenImageDenoiser")
