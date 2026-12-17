"""Render preview contact frames of the rigged Footman GLB (verifies the exported asset).

Usage (env vars):
  ACTIONS=Walk,Idle FRAMES=1,7,13,19 VIEWS=side34,front OUT=/tmp/footman_work/preview \
    /Applications/Blender.app/Contents/MacOS/Blender -b --python tools/blender_preview_footman.py
"""
import bpy
import math
import os
import sys
from mathutils import Vector

ROOT = "/Users/shihuajun/DsThinking/game-1"
GLB = os.environ.get("GLB", os.path.join(ROOT, "data/models/footmen_rigged.glb"))
OUT = os.environ.get("OUT", "/tmp/footman_work/preview")
ACTIONS = [a for a in os.environ.get("ACTIONS", "Walk").split(",") if a]
FRAMES = [int(f) for f in os.environ.get("FRAMES", "1,7,13,19").split(",") if f]
VIEWS = [v for v in os.environ.get("VIEWS", "side34").split(",") if v]
RES = int(os.environ.get("RES", "420"))
SAMPLES = int(os.environ.get("SAMPLES", "8"))
os.makedirs(OUT, exist_ok=True)

VIEWS_DEF = {
    "side": ((0.0, -8.0, 1.15), (0.0, 0.0, 1.0), 3.0),
    "side_x": ((8.0, 0.0, 1.15), (0.0, 0.0, 1.0), 3.0),
    "back": ((-8.0, 0.0, 1.15), (0.0, 0.0, 1.0), 3.0),
    "side34": ((-4.5, -6.0, 1.7), (0.0, 0.0, 1.0), 3.0),
    "front34": ((4.2, -4.2, 2.3), (0.0, 0.0, 0.95), 3.0),
    "back34": ((-4.2, 3.6, 2.3), (0.0, 0.0, 0.95), 3.0),
    "top": ((0.01, -0.01, 8.0), (0.0, 0.0, 0.0), 3.0),
}

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=GLB)

rig = next(o for o in scene.objects if o.type == "ARMATURE")
mesh_obj = next(o for o in scene.objects if o.type == "MESH")
for o in list(scene.objects):
    if o.type in {"CAMERA", "LIGHT"}:
        bpy.data.objects.remove(o, do_unlink=True)

print("[preview] actions:", [a.name for a in bpy.data.actions])

# camera
cam_data = bpy.data.cameras.new("Cam")
cam_data.type = "ORTHO"
cam = bpy.data.objects.new("Cam", cam_data)
scene.collection.objects.link(cam)
scene.camera = cam

# light
sun_data = bpy.data.lights.new("Sun", "SUN")
sun_data.energy = 4.0
sun = bpy.data.objects.new("Sun", sun_data)
sun.rotation_euler = (math.radians(55), math.radians(15), math.radians(35))
scene.collection.objects.link(sun)

world = bpy.data.worlds.new("W")
scene.world = world
world.use_nodes = True
bg = next(n for n in world.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.55, 0.62, 0.72, 1.0)
bg.inputs[1].default_value = 0.8

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = SAMPLES
scene.cycles.use_denoising = False
scene.render.resolution_x = RES
scene.render.resolution_y = RES
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.film_transparent = False
scene.render.fps = 24

rig.animation_data_create()


def point_cam(loc, target):
    cam.location = Vector(loc)
    direction = Vector(target) - Vector(loc)
    cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


for action_name in ACTIONS:
    act = None
    for a in bpy.data.actions:
        if a.name == action_name or a.name.endswith("|" + action_name) or a.name.split("|")[-1] == action_name:
            act = a
            break
    if act is None:
        print("[preview] missing action", action_name, "have", [a.name for a in bpy.data.actions])
        continue
    rig.animation_data.action = act
    # action slot (Blender 4.4+ slotted actions)
    try:
        if hasattr(rig.animation_data, "action_slot") and act.slots:
            rig.animation_data.action_slot = act.slots[0]
    except Exception as exc:
        print("[preview] slot issue:", exc)
    for vname in VIEWS:
        loc, target, scale = VIEWS_DEF[vname]
        point_cam(loc, target)
        cam_data.ortho_scale = scale
        for f in FRAMES:
            scene.frame_set(f)
            bpy.context.view_layer.update()
            scene.render.filepath = os.path.join(OUT, f"{action_name}_{vname}_{f:03d}.png")
            bpy.ops.render.render(write_still=True)
            print("[preview] wrote", scene.render.filepath)
