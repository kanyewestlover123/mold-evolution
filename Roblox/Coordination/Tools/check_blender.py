"""Run with Blender --background --python to verify local asset authoring."""
import json
import os
import tempfile
from pathlib import Path

import bpy

output = Path(tempfile.mkdtemp(prefix="codex-blender-check-"))
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0, 0))
cube = bpy.context.object
cube.name = "BlenderConnectionTest"
material = bpy.data.materials.new("TestGreen")
material.diffuse_color = (0.2, 0.8, 0.15, 1.0)
cube.data.materials.append(material)
blend_path = output / "connection-test.blend"
export_path = output / "connection-test.fbx"
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
bpy.ops.export_scene.fbx(filepath=str(export_path), use_selection=True, object_types={"MESH"})
bpy.ops.wm.open_mainfile(filepath=str(blend_path))
assert bpy.data.objects.get("BlenderConnectionTest") is not None
assert len(bpy.data.objects["BlenderConnectionTest"].data.vertices) == 8
assert export_path.stat().st_size > 0
print("CODEX_BLENDER_CHECK=" + json.dumps({
    "status": "passed",
    "version": bpy.app.version_string,
    "executable": bpy.app.binary_path,
    "blend_file": str(blend_path),
    "fbx_file": str(export_path),
    "fbx_bytes": export_path.stat().st_size,
    "checks": ["Python execution", "mesh creation", "material creation", "save and reopen blend", "FBX export"],
}))
