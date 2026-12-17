import sys; sys.path.insert(0, "/tmp/bl_np")
import bpy, math
from mathutils import Vector, Quaternion

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="/Users/shihuajun/DsThinking/game-1/data/models/footmen_lowpoly.glb")
mesh = [o for o in bpy.data.objects if o.type == 'MESH'][0]
mesh.name = "FootmanMesh"
bpy.context.view_layer.objects.active = mesh
bpy.ops.object.select_all(action='DESELECT'); mesh.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

# Armature
arm_data = bpy.data.armatures.new("FootmanArmature")
arm = bpy.data.objects.new("FootmanArmature", arm_data)
bpy.context.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
eb = arm_data.edit_bones
def add_bone(name, head, tail, parent=None):
    b = eb.new(name); b.head = Vector(head); b.tail = Vector(tail)
    if parent: b.parent = eb[parent]
    return b
# Blender coords: X forward, Y side (left = -Y), Z up
add_bone("root", (0, 0, 0), (0, 0, 0.2))
add_bone("hips", (0, 0, 0.88), (0, 0, 1.15), "root")
add_bone("spine", (0, 0, 1.15), (0, 0, 1.55), "hips")
add_bone("head", (0, 0, 1.55), (0, 0, 1.95), "spine")
add_bone("thigh.L", (0, -0.38, 0.86), (0, -0.38, 0.46), "hips")
add_bone("shin.L", (0, -0.38, 0.46), (0, -0.38, 0.06), "thigh.L")
add_bone("thigh.R", (0, 0.38, 0.86), (0, 0.38, 0.46), "hips")
add_bone("shin.R", (0, 0.38, 0.46), (0, 0.38, 0.06), "thigh.R")
add_bone("upper_arm.L", (0, -0.6, 1.36), (0, -0.85, 1.05), "spine")
add_bone("forearm.L", (0, -0.85, 1.05), (0, -0.98, 0.78), "upper_arm.L")
add_bone("upper_arm.R", (0, 0.6, 1.36), (0, 0.85, 1.10), "spine")
add_bone("forearm.R", (0, 0.85, 1.10), (0, 0.98, 0.80), "upper_arm.R")
bpy.ops.object.mode_set(mode='OBJECT')

# Manual vertex-group weights by region (in Blender coords)
groups = {}
for name in ["root","hips","spine","head","thigh.L","shin.L","thigh.R","shin.R","upper_arm.L","forearm.L","upper_arm.R","forearm.R"]:
    groups[name] = mesh.vertex_groups.new(name=name)
def clamp(x, a=0.0, b=1.0): return max(a, min(b, x))
def smooth(x): x = clamp(x); return x*x*(3-2*x)
for v in mesh.data.vertices:
    x, y, z = v.co
    side = abs(y)
    w = {}
    # legs
    if z < 0.98 and ((y < -0.04 and -0.66 < y < -0.04) or (y > 0.04 and 0.04 < y < 0.60)):
        leg_side = "L" if y < 0 else "R"
        hipw = smooth((0.98 - z) / 0.28)      # blend into hips near top
        legw = 1.0 - hipw
        if legw > 0.001:
            # below knee z<0.46 -> shin; smooth blend around knee
            shinw = smooth((0.50 - z) / 0.18)
            w["thigh." + leg_side] = legw * (1.0 - shinw)
            w["shin." + leg_side] = legw * shinw
        if hipw > 0.001:
            w["hips"] = w.get("hips", 0.0) + hipw
    # torso / spine
    if z >= 0.90 and z < 1.55 and abs(y) < 0.52:
        if "hips" not in w:
            tw = smooth((z - 0.90) / 0.25)  # 0 at hips -> 1 at spine
            w["hips"] = tw * 0.5
            w["spine"] = 1.0 - tw * 0.5
    # head
    if z >= 1.50 and abs(y) < 0.45:
        hw = smooth((z - 1.45) / 0.20)
        w["head"] = hw
        if hw < 0.999:
            w["spine"] = w.get("spine", 0.0) + (1.0 - hw)
    # arms (shield side y>0.6, sword side y<-0.6); only above hip and not central sword? 
    if z >= 0.75 and abs(y) >= 0.52 and z < 1.75:
        arm_side = "L" if y < 0 else "R"
        # avoid legs/feet: arms only higher than 0.75 and beyond torso width
        aw = smooth((z - 0.72) / 0.15)
        fa = smooth((1.05 - z) / 0.25) if z < 1.05 else 0.0
        if aw > 0.001:
            w["upper_arm." + arm_side] = w.get("upper_arm." + arm_side, 0.0) + aw * (1.0 - fa)
            w["forearm." + arm_side] = w.get("forearm." + arm_side, 0.0) + aw * fa
            if z >= 1.40:
                # blend shoulder region into spine
                w["spine"] = w.get("spine", 0.0) + 0.3
    # fallback: everything else -> spine/hips blend by height
    if not w:
        if z < 1.15: w["hips"] = 1.0
        elif z < 1.55: w["spine"] = 1.0
        else: w["head"] = 1.0
    # normalize
    tot = sum(w.values())
    if tot <= 0: w = {"spine": 1.0}; tot = 1.0
    for name, val in w.items():
        if val > 1e-5:
            groups[name].add([v.index], val / tot, 'REPLACE')
# Armature modifier & parent
mesh.parent = arm
mod = mesh.modifiers.new("Armature", 'ARMATURE'); mod.object = arm
print("weights assigned")

# Walk action
arm.animation_data_create()
action = bpy.data.actions.new("Walk")
arm.animation_data.action = action
pb = arm.pose.bones

def q_axis(name, axis_world, angle):
    b = arm.data.bones[name]
    M = b.matrix_local.to_3x3()
    axis_local = M.inverted() @ Vector(axis_world)
    return Quaternion(axis_local.normalized(), angle)
def key(name, axis, angle, frame):
    p = pb[name]; p.rotation_mode = 'QUATERNION'
    p.rotation_quaternion = q_axis(name, axis, angle)
    p.keyframe_insert(data_path="rotation_quaternion", frame=frame)

F = 24
for i in range(F + 1):
    t = i / F
    ph = t * math.tau
    sw = math.sin(ph)
    fr = i + 1
    # legs swing forward/back around side axis (Blender Y) for forward X
    key("thigh.L", (0,1,0), 0.55 * sw, fr)
    key("thigh.R", (0,1,0), -0.55 * sw, fr)
    key("shin.L", (0,1,0), max(0.0, -sw) * 0.6, fr)
    key("shin.R", (0,1,0), max(0.0, sw) * 0.6, fr)
    key("upper_arm.L", (0,1,0), -0.35 * sw, fr)
    key("upper_arm.R", (0,1,0), 0.25 * sw, fr)
    key("spine", (0,1,0), 0.06 * sw, fr)
    pb["root"].location = (0.0, abs(sw) * 0.035, 0.0)
    pb["root"].keyframe_insert(data_path="location", frame=fr)

scene = bpy.context.scene
scene.frame_start = 1; scene.frame_end = F + 1; scene.render.fps = 24
# name action cleanly for glTF animation name
action.name = "Walk"
bpy.ops.export_scene.gltf(filepath="/tmp/footman_rigged.glb", export_format='GLB',
    export_animations=True, export_nla_strips=False, export_frame_range=True,
    export_force_sampling=True, export_apply=False, export_yup=True)
print("EXPORTED ok")
