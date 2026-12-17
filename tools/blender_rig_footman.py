"""Build the complete rig + animation set for the alliance Footman model.

Run headless:
    /Applications/Blender.app/Contents/MacOS/Blender -b --python tools/blender_rig_footman.py

Input : data/models/footmen_lowpoly.glb   (static mesh, X=forward, Y=left, Z=up, height 2.0)
Output: tools/blender/footman_rigged.blend  (rig + actions, editable in Blender; outside Godot's res:// scan)
        data/models/footmen_rigged.glb    (game-ready GLB: Idle/Walk/Attack/Hit/Death)
"""
import bpy
import math
import os
import sys
from mathutils import Vector, Quaternion

ROOT = "/Users/shihuajun/DsThinking/game-1"
SRC = os.path.join(ROOT, "data/models/footmen_lowpoly.glb")
OUT_BLEND = os.path.join(ROOT, "tools/blender/footman_rigged.blend")
OUT_GLB = os.path.join(ROOT, "data/models/footmen_rigged.glb")
FPS = 24

# ---------------------------------------------------------------- skeleton ---
# Character faces +X, left side is +Y (shield), right side is -Y (sword).
# name: (head, tail, parent, deform)
BONES = {
    "root":       ((0.0, 0.0, 0.0),      (0.0, 0.0, 0.25),     None,        False),
    "hips":       ((-0.05, 0.0, 0.84),   (-0.05, 0.0, 1.02),   "root",      True),
    "spine":      ((-0.05, 0.0, 1.02),   (-0.07, 0.0, 1.26),   "hips",      True),
    "chest":      ((-0.07, 0.0, 1.26),   (-0.06, 0.0, 1.46),   "spine",     True),
    "neck":       ((-0.06, 0.0, 1.46),   (-0.10, 0.0, 1.56),   "chest",     True),
    "head":       ((-0.10, 0.0, 1.56),   (-0.32, 0.0, 1.86),   "neck",      True),

    # right arm = sword arm (-Y)
    "shoulder.R": ((-0.05, -0.16, 1.42), (-0.05, -0.36, 1.38), "chest",     True),
    "upper_arm.R": ((-0.05, -0.36, 1.38), (-0.04, -0.58, 1.12), "shoulder.R", True),
    "forearm.R":  ((-0.04, -0.58, 1.12), (0.04, -0.72, 0.94),  "upper_arm.R", True),
    "hand.R":     ((0.04, -0.72, 0.94),  (0.10, -0.76, 0.82),  "forearm.R", True),

    # left arm = shield arm (+Y), held behind the shield slab
    "shoulder.L": ((-0.05, 0.16, 1.42),  (-0.04, 0.36, 1.38),  "chest",     True),
    "upper_arm.L": ((-0.04, 0.36, 1.38), (0.05, 0.44, 1.10),   "shoulder.L", True),
    "forearm.L":  ((0.05, 0.44, 1.10),   (0.12, 0.38, 0.94),   "upper_arm.L", True),
    "hand.L":     ((0.12, 0.38, 0.94),   (0.16, 0.36, 0.84),   "forearm.L", True),
    "shield":     ((0.16, 0.36, 0.95),   (0.42, 0.50, 1.45),   "hand.L",    True),

    # right leg (-Y, back foot in rest pose)
    "thigh.R":    ((-0.08, -0.17, 0.84), (-0.27, -0.30, 0.48), "hips",      True),
    "shin.R":     ((-0.27, -0.30, 0.48), (-0.32, -0.42, 0.12), "thigh.R",   True),
    "foot.R":     ((-0.32, -0.42, 0.12), (-0.17, -0.45, 0.04), "shin.R",    True),
    "toe.R":      ((-0.17, -0.45, 0.04), (-0.06, -0.45, 0.03), "foot.R",    True),

    # left leg (+Y, front foot in rest pose)
    "thigh.L":    ((-0.02, 0.13, 0.84),  (-0.08, 0.15, 0.48),  "hips",      True),
    "shin.L":     ((-0.08, 0.15, 0.48),  (-0.05, 0.16, 0.12),  "thigh.L",   True),
    "foot.L":     ((-0.05, 0.16, 0.12),  (0.05, 0.17, 0.04),   "shin.L",    True),
    "toe.L":      ((0.05, 0.17, 0.04),   (0.16, 0.18, 0.03),   "foot.L",    True),
}


def clean_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 1
    scene.frame_end = 25


def import_body():
    bpy.ops.import_scene.gltf(filepath=SRC)
    meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active
    body.name = "FootmanBody"
    body.data.name = "FootmanBodyMesh"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # drop any imported cameras / lights
    for o in list(bpy.context.scene.objects):
        if o.type in {"CAMERA", "LIGHT"}:
            bpy.data.objects.remove(o, do_unlink=True)
    return body


def build_armature():
    arm = bpy.data.armatures.new("FootmanRig")
    rig = bpy.data.objects.new("FootmanRig", arm)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    ebs = arm.edit_bones
    for name, (head, tail, parent, deform) in BONES.items():
        eb = ebs.new(name)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        eb.use_deform = deform
        eb.roll = 0.0
    for name, (head, tail, parent, deform) in BONES.items():
        if parent:
            ebs[name].parent = ebs[parent]
            ebs[name].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.show_in_front = True
    arm.display_type = "OCTAHEDRAL"
    return rig


# ---------------------------------------------------------------- weights ---
def smoothstep01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def _closest_on_seg(p, a, b):
    ab = b - a
    L2 = ab.length_squared
    if L2 <= 1e-12:
        return a, 0.0, (p - a).length
    t = max(0.0, min(1.0, (p - a).dot(ab) / L2))
    q = a + ab * t
    return q, t, (p - q).length


def polyline_param(p, pts):
    """Return (arc-length s of closest point, distance)."""
    cum = 0.0
    best_s, best_d = 0.0, 1e9
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        q, t, d = _closest_on_seg(p, a, b)
        if d < best_d:
            best_d = d
            best_s = cum + t * (b - a).length
        cum += (b - a).length
    return best_s, best_d


def chain_weights(s, names, bounds, widths):
    """Pieces of a chain blended around joint arc-lengths."""
    F = []
    for b, w in zip(bounds, widths):
        F.append(smoothstep01((s - b) / (2 * w) + 0.5))
    out = {}
    out[names[0]] = 1.0 - F[0]
    for i in range(1, len(names) - 1):
        out[names[i]] = F[i - 1] - F[i]
    out[names[-1]] = F[-1]
    return {k: v for k, v in out.items() if v > 1e-4}


def _chain_setup(bone_names, bound_bones, widths):
    """Build polyline from bone heads/tails. bound_bones: index into names where boundary sits."""
    pts = []
    for n in bone_names:
        h = Vector(BONES[n][0])
        t = Vector(BONES[n][1])
        if not pts:
            pts.append(h)
        pts.append(t)
    # boundaries at joints: before bone i (i>0) the joint is bone[i] head
    bounds = []
    cum = 0.0
    seg_lens = []
    for i in range(len(pts) - 1):
        seg_lens.append((pts[i + 1] - pts[i]).length)
    for idx in bound_bones:
        # boundary = head of bone names[idx] = point idx (since pts[0]=head of names[0], pts[k]=tail of names[k-1]=head of names[k])
        bounds.append(sum(seg_lens[:idx]))
    return pts, bounds


def build_weights(body, rig):
    torso_pts = [Vector(BONES[n][0]) for n in ("hips", "spine", "chest", "neck", "head")]
    torso_pts.append(Vector(BONES["head"][1]))
    torso_names = ["hips", "spine", "chest", "neck", "head"]
    torso_bounds = []
    cum = 0.0
    for i in range(1, len(torso_pts)):
        cum += (torso_pts[i] - torso_pts[i - 1]).length
        if i < len(torso_pts) - 1:
            torso_bounds.append(cum)
    torso_widths = [0.07, 0.07, 0.04, 0.05]

    legR_pts = [Vector(BONES[n][0]) for n in ("thigh.R", "shin.R", "foot.R", "toe.R")] + [Vector(BONES["toe.R"][1])]
    legL_pts = [Vector(BONES[n][0]) for n in ("thigh.L", "shin.L", "foot.L", "toe.L")] + [Vector(BONES["toe.L"][1])]
    leg_bounds = [0.0]
    cum = 0.0
    for i in range(len(legR_pts) - 2):
        cum += (legR_pts[i + 1] - legR_pts[i]).length
        leg_bounds.append(cum)
    leg_widths = [0.10, 0.07, 0.05, 0.03]

    armR_pts = [Vector(BONES[n][0]) for n in ("shoulder.R", "upper_arm.R", "forearm.R", "hand.R")] + [Vector(BONES["hand.R"][1])]
    armL_pts = [Vector(BONES[n][0]) for n in ("shoulder.L", "upper_arm.L", "forearm.L", "hand.L")] + [Vector(BONES["hand.L"][1])]
    armR_names = ["chest", "shoulder.R", "upper_arm.R", "forearm.R", "hand.R"]
    armL_names = ["chest", "shoulder.L", "upper_arm.L", "forearm.L", "hand.L"]
    arm_bounds = [0.0]
    cum = 0.0
    for i in range(len(armR_pts) - 2):
        cum += (armR_pts[i + 1] - armR_pts[i]).length
        arm_bounds.append(cum)
    arm_widths = [0.05, 0.06, 0.06, 0.04]

    W = []
    stats = {"shield": 0, "sword": 0, "scabbard": 0, "legR": 0, "legL": 0, "armR": 0, "armL": 0, "torso": 0}
    for v in body.data.vertices:
        p = v.co
        x, y, z = p
        # rigid accessories
        # Shield: the main slab (x>0.19) plus its rear/left rim strip
        # (x 0.135..0.19, y>0.72) which previously leaked into the left
        # leg / arm groups and tore the shield when those bones moved.
        if y > -0.30 and z < 1.72 and (x > 0.19 or (y > 0.72 and x > 0.135)):
            W.append({"shield": 1.0})
            stats["shield"] += 1
            continue
        if y < -0.60 and x > -0.05 and z > 0.72:
            W.append({"hand.R": 1.0})
            stats["sword"] += 1
            continue
        if y < -0.50 and x < 0.05 and 0.40 < z < 1.16:
            W.append({"hips": 1.0})
            stats["scabbard"] += 1
            continue
        # legs
        if z < 0.95 and y < -0.05 and x > -0.75:
            s, _ = polyline_param(p, legR_pts)
            W.append(chain_weights(s, ["hips", "thigh.R", "shin.R", "foot.R", "toe.R"], leg_bounds, leg_widths))
            stats["legR"] += 1
            continue
        if z < 0.95 and y > 0.0 and x < 0.20:
            s, _ = polyline_param(p, legL_pts)
            W.append(chain_weights(s, ["hips", "thigh.L", "shin.L", "foot.L", "toe.L"], leg_bounds, leg_widths))
            stats["legL"] += 1
            continue
        # arms
        _, d_torso = polyline_param(p, torso_pts)
        if z > 0.70 and y < -0.40 and z < 1.72:
            s, d_arm = polyline_param(p, armR_pts)
            if d_arm < d_torso + 0.10:
                W.append(chain_weights(s, armR_names, arm_bounds, arm_widths))
                stats["armR"] += 1
                continue
        if z > 0.70 and y > 0.30 and x < 0.20 and z < 1.72:
            s, d_arm = polyline_param(p, armL_pts)
            if d_arm < d_torso + 0.10:
                W.append(chain_weights(s, armL_names, arm_bounds, arm_widths))
                stats["armL"] += 1
                continue
        # torso chain
        s, _ = polyline_param(p, torso_pts)
        W.append(chain_weights(s, torso_names, torso_bounds, torso_widths))
        stats["torso"] += 1
    print("[rig] procedural weights:", stats)
    return W


def read_weights(body):
    groups = [g.name for g in body.vertex_groups]
    W = []
    for v in body.data.vertices:
        d = {}
        for g in v.groups:
            name = groups[g.group]
            if g.weight > 1e-5:
                d[name] = d.get(name, 0.0) + g.weight
        W.append(d)
    return W


def apply_weights(body, W, index_limit=4):
    for g in list(body.vertex_groups):
        body.vertex_groups.remove(g)
    names = sorted({n for d in W for n in d})
    vgs = {n: body.vertex_groups.new(name=n) for n in names}
    for v, d in zip(body.data.vertices, W):
        if not d:
            vgs[names[0]].add([v.index], 1.0, "REPLACE")
            continue
        items = sorted(((k, w) for k, w in d.items() if w > 1e-4), key=lambda kv: -kv[1])[:index_limit]
        tot = sum(w for _, w in items)
        if tot <= 0:
            vgs[names[0]].add([v.index], 1.0, "REPLACE")
            continue
        for k, w in items:
            vgs[k].add([v.index], w / tot, "REPLACE")


def override_weights(body, rig, W):
    """Rigid accessories + cleanup on top of automatic heat weights."""
    deform = {n for n, (_, _, _, d) in BONES.items() if d}
    fixed = 0
    for v in body.data.vertices:
        x, y, z = v.co
        d = W[v.index]
        # shield slab (+Y front) -> shield bone, rigid
        if y > 0.20 and x > 0.20:
            W[v.index] = {"shield": 1.0}
            fixed += 1
            continue
        # sword blade / grip / sword hand -> hand.R, rigid
        if y < -0.58 and x > 0.02 and z > 0.72:
            W[v.index] = {"hand.R": 1.0}
            fixed += 1
            continue
        # scabbard on right hip -> hips, rigid
        if x < -0.12 and y < -0.60 and 0.35 < z < 1.15:
            W[v.index] = {"hips": 1.0}
            fixed += 1
            continue
        # drop non-deform weights (root etc.)
        W[v.index] = {k: w for k, w in d.items() if k in deform}
    print(f"[rig] rigid overrides applied to {fixed} vertices")
    return fixed


# ------------------------------------------------------------- animation ----
def axis_quat(pb, axis, angle):
    """Quaternion rotating around a world axis, expressed in bone rest space."""
    m = pb.bone.matrix_local.to_3x3()
    local_axis = (m.inverted() @ Vector(axis)).normalized()
    return Quaternion(local_axis, angle)


def set_pose(rig, pose):
    """pose: {bone: [(axis, angle), ...]} degrees; special 'root_loc': (dx,dy,dz)."""
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector((0, 0, 0))
    for key, value in pose.items():
        if key == "root_loc":
            pb = rig.pose.bones["root"]
            m = pb.bone.matrix_local.to_3x3().inverted()
            pb.location = m @ Vector(value)
            continue
        pb = rig.pose.bones[key]
        q = Quaternion()
        for axis, deg in value:
            q = q @ axis_quat(pb, axis, math.radians(deg))
        pb.rotation_quaternion = q


def key_pose(rig, frame, pose, bones):
    set_pose(rig, pose)
    for name in bones:
        pb = rig.pose.bones[name]
        pb.keyframe_insert("rotation_quaternion", frame=frame)
        if name == "root":
            pb.keyframe_insert("location", frame=frame)


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


def lerp_pose(a, b, t):
    """Interpolate two pose dicts (list of (axis, deg)) keyed by bone."""
    keys = set(a) | set(b)
    out = {}
    for k in keys:
        if k == "root_loc":
            va = Vector(a.get(k, (0, 0, 0)))
            vb = Vector(b.get(k, (0, 0, 0)))
            out[k] = tuple(va.lerp(vb, t))
            continue
        la = list(a.get(k, []))
        lb = list(b.get(k, []))
        # entries are (axis, angle); align by order
        entries = []
        for i in range(max(len(la), len(lb))):
            aa = la[i] if i < len(la) else (lb[i][0], 0.0)
            bb = lb[i] if i < len(lb) else (la[i][0], 0.0)
            entries.append((aa[0], aa[1] + (bb[1] - aa[1]) * t))
        out[k] = entries
    return out


def make_action(rig, name, frames, pose_fn, loop=True):
    """Create an action. pose_fn(t) -> pose dict; t in [0,1] across frames."""
    rig.animation_data_create()
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    anim_bones = [n for n in BONES]
    for i, f in enumerate(frames):
        t = (f - frames[0]) / max(1, (frames[-1] - frames[0]))
        pose = pose_fn(t)
        key_pose(rig, f, pose, anim_bones)
    act.frame_range = (frames[0], frames[-1])
    for fc in act.fcurves:
        for kp in fc.keyframe_points:
            kp.interpolation = "LINEAR"
    rig.animation_data.action = None
    return act


def ground_clamp(rig, body, act, frames):
    """Shift the root vertically per frame so the lowest mesh point sits at z=0."""
    rig.animation_data.action = act
    try:
        if hasattr(rig.animation_data, "action_slot") and act.slots:
            rig.animation_data.action_slot = act.slots[0]
    except Exception:
        pass
    root = rig.pose.bones["root"]
    m_inv = root.bone.matrix_local.to_3x3().inverted()
    scene = bpy.context.scene
    for f in frames:
        scene.frame_set(f)
        dg = bpy.context.evaluated_depsgraph_get()
        ev = body.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ev.matrix_world
        minz = min((mw @ v.co).z for v in me.vertices)
        ev.to_mesh_clear()
        delta_local = m_inv @ Vector((0.0, 0.0, -minz))
        root.location = root.location + delta_local
        root.keyframe_insert("location", frame=f)
    rig.animation_data.action = None


# World axes (character faces +X, left +Y, up +Z)
AY = (0, 1, 0)   # + = upward bones lean forward / thigh swings backward / shin bends back / foot toe down
AX = (1, 0, 0)   # + = tilt/roll toward the right (-Y side down)
AZ = (0, 0, 1)   # + = yaw turn left (right side moves forward)


def walk_pose(t):
    ph = 2 * math.pi * t
    s = math.sin(ph)
    c = math.cos(ph)
    # Rest pose has the right (sword) leg drawn back and the left (shield) leg
    # planted forward; bring both thighs to vertical first, then add a symmetric
    # swing cycle around that neutral.
    biasR = 27.8
    # Shield-side leg: a smaller forward reach so the foot never drives into the
    # bottom rim of the shield (which is held tilted forward during the march).
    biasL = 0.0
    A_hip = 17.0
    fR = biasR + A_hip * s
    fL = biasL - A_hip * s
    K0 = 6.0
    Kamp = 38.0
    kneeR = K0 + Kamp * max(0.0, math.cos(ph + 0.25)) ** 1.5
    kneeL = K0 + Kamp * max(0.0, math.cos(ph + math.pi + 0.25)) ** 1.5
    # keep the foot sole roughly level, with a small heel/toe roll
    pitchR = 8.0 * math.sin(ph + 0.25) - 2.0
    pitchL = 8.0 * math.sin(ph + math.pi + 0.25) - 2.0
    footR = pitchR + fR - kneeR
    footL = pitchL + fL - kneeL
    toeR = 4.0 * max(0.0, -math.sin(ph + 0.25))
    toeL = 4.0 * max(0.0, -math.sin(ph + math.pi + 0.25))
    bob = 0.03 * math.sin(2 * ph + 0.5)
    sway = 0.04 * math.sin(ph + 0.3)
    return {
        "root_loc": (0.0, sway, bob),
        "root": [(AY, 0.0)],
        "hips": [(AZ, 5.0 * s), (AX, 5.0 * c), (AY, 2.0)],
        "spine": [(AY, 4.0), (AZ, -3.0 * s), (AX, -2.0 * c)],
        "chest": [(AY, 4.0 + 1.0 * math.sin(2 * ph)), (AZ, -6.0 * s), (AX, -2.5 * c)],
        "neck": [(AZ, 2.0 * s)],
        "head": [(AY, -5.0 + 1.5 * math.sin(2 * ph + 0.3)), (AZ, 3.0 * s)],
        "shoulder.R": [(AZ, -3.0 * s)],
        "upper_arm.R": [(AY, 8.0 * s + 1.0), (AX, 2.0 * c)],
        "forearm.R": [(AY, 3.0 * s + 1.0)],
        "hand.R": [(AY, 2.0 * s)],
        "shoulder.L": [(AZ, -3.0 * s)],
        # Shield arm reaches slightly forward and the shield tilts its bottom rim
        # forward, opening room for the left leg to stride behind it.
        "upper_arm.L": [(AY, -8.0 - 3.5 * s), (AX, -1.5 * c)],
        "forearm.L": [(AY, -6.0 - 1.5 * s)],
        "shield": [(AY, -10.0 + 2.0 * math.sin(2 * ph + 0.6)), (AX, 1.5 * s)],
        "thigh.R": [(AY, -fR)],
        "shin.R": [(AY, kneeR)],
        "foot.R": [(AY, footR)],
        "toe.R": [(AY, toeR)],
        "thigh.L": [(AY, -fL)],
        "shin.L": [(AY, kneeL)],
        "foot.L": [(AY, footL)],
        "toe.L": [(AY, toeL)],
    }


def idle_pose(t):
    ph = 2 * math.pi * t
    s = math.sin(ph)
    s2 = math.sin(2 * ph)
    return {
        "root_loc": (0.0, 0.0, 0.012 * s),
        "hips": [(AZ, 1.5 * s), (AX, 1.2 * s)],
        "spine": [(AY, 1.5 + 1.0 * s)],
        "chest": [(AY, 1.0 + 1.4 * s)],
        "neck": [(AY, -1.0 * s)],
        "head": [(AY, -2.0 + 1.2 * s), (AZ, 1.5 * math.sin(ph + 0.8))],
        "shoulder.R": [(AY, -1.5 * s)],
        "upper_arm.R": [(AY, 2.0 * s), (AX, 1.5 * s)],
        "forearm.R": [(AY, 1.5 * s)],
        "hand.R": [(AY, 2.0 * s)],
        "shoulder.L": [(AY, -0.4 * s)],
        "upper_arm.L": [(AY, -2.0 - 0.8 * s)],
        "forearm.L": [(AY, -1.2 - 0.6 * s)],
        "shield": [(AY, -1.5 - 0.8 * s), (AX, 1.0 * s2)],
    }


def attack_pose(t):
    # 0-0.28 windup (sword raised back), 0.28-0.52 strike, 0.52-0.66 hold, 0.66-1 recover
    rest = {}
    wind = {
        "root_loc": (-0.06, 0.0, 0.03),
        "hips": [(AZ, -6.0)],
        "spine": [(AY, -4.0), (AZ, -6.0)],
        "chest": [(AY, -8.0), (AZ, -10.0)],
        "neck": [(AZ, 4.0)],
        "head": [(AY, 4.0), (AZ, 6.0)],
        "shoulder.R": [(AY, -8.0)],
        "upper_arm.R": [(AY, 55.0), (AX, 25.0)],
        "forearm.R": [(AY, 35.0)],
        "hand.R": [(AY, 10.0)],
        "shoulder.L": [(AY, -3.0)],
        "upper_arm.L": [(AY, -8.0), (AX, -6.0)],
        "forearm.L": [(AY, -5.0)],
        "shield": [(AY, -5.0)],
        "thigh.R": [(AY, 8.0)],
        "shin.R": [(AY, 6.0)],
        "thigh.L": [(AY, -8.0)],
        "shin.L": [(AY, 4.0)],
    }
    hit = {
        "root_loc": (0.10, 0.0, -0.04),
        "hips": [(AZ, 4.0)],
        "spine": [(AY, 10.0), (AZ, 4.0)],
        "chest": [(AY, 14.0), (AZ, 8.0)],
        "neck": [(AZ, -3.0)],
        "head": [(AY, -6.0), (AZ, -6.0)],
        "shoulder.R": [(AY, 10.0)],
        "upper_arm.R": [(AY, -55.0), (AX, -8.0)],
        "forearm.R": [(AY, -22.0)],
        "hand.R": [(AY, -10.0)],
        "shoulder.L": [(AY, -6.0)],
        "upper_arm.L": [(AY, -10.0), (AX, 4.0)],
        "forearm.L": [(AY, -4.0)],
        "shield": [(AY, -6.0)],
        "thigh.R": [(AY, -14.0)],
        "shin.R": [(AY, 18.0)],
        "foot.R": [(AY, -6.0)],
        "thigh.L": [(AY, 12.0)],
        "shin.L": [(AY, 6.0)],
        "foot.L": [(AY, 4.0)],
    }
    if t < 0.28:
        return lerp_pose(rest, wind, smooth(t / 0.28))
    if t < 0.52:
        return lerp_pose(wind, hit, smooth((t - 0.28) / 0.24))
    if t < 0.66:
        return lerp_pose(hit, hit, 0.0)
    return lerp_pose(hit, rest, smooth((t - 0.66) / 0.34))


def hit_pose(t):
    rest = {}
    flinch = {
        "root_loc": (-0.07, 0.0, -0.02),
        "hips": [(AY, -4.0)],
        "spine": [(AY, -12.0), (AZ, 4.0)],
        "chest": [(AY, -10.0), (AZ, 6.0)],
        "neck": [(AY, -6.0)],
        "head": [(AY, -10.0), (AZ, 6.0)],
        "shoulder.R": [(AY, -4.0)],
        "upper_arm.R": [(AY, 12.0)],
        "forearm.R": [(AY, 10.0)],
        "shoulder.L": [(AY, -2.0)],
        "upper_arm.L": [(AY, -5.0), (AX, 5.0)],
        "forearm.L": [(AY, -3.0)],
        "shield": [(AY, -2.0)],
        "thigh.R": [(AY, 6.0)],
        "shin.R": [(AY, 10.0)],
        "thigh.L": [(AY, -6.0)],
        "shin.L": [(AY, 8.0)],
    }
    if t < 0.22:
        return lerp_pose(rest, flinch, smooth(t / 0.22))
    if t < 0.45:
        return lerp_pose(flinch, flinch, 0.0)
    return lerp_pose(flinch, rest, smooth((t - 0.45) / 0.55))


def death_pose(t):
    rest = {}
    stagger = {
        "root_loc": (-0.10, 0.0, 0.0),
        "root": [(AY, -6.0)],
        "hips": [(AY, -2.0)],
        "spine": [(AY, -8.0)],
        "chest": [(AY, -8.0)],
        "neck": [(AY, -6.0)],
        "head": [(AY, -10.0)],
        "upper_arm.R": [(AY, 30.0), (AX, 10.0)],
        "forearm.R": [(AY, 20.0)],
        "shoulder.L": [(AY, -3.0)],
        "upper_arm.L": [(AY, -8.0), (AX, -4.0)],
        "forearm.L": [(AY, -4.0)],
        "shield": [(AY, -3.0)],
        "thigh.R": [(AY, 14.0)],
        "shin.R": [(AY, 24.0)],
        "thigh.L": [(AY, 8.0)],
        "shin.L": [(AY, 18.0)],
    }
    fallen = {
        "root_loc": (0.0, 0.0, -0.42),
        "hips": [(AY, 4.0)],
        "spine": [(AY, 12.0)],
        "chest": [(AY, 16.0)],
        "neck": [(AY, 8.0)],
        "head": [(AY, 18.0)],
        "shoulder.R": [(AY, 4.0)],
        "upper_arm.R": [(AY, 25.0), (AX, 22.0)],
        "forearm.R": [(AY, 12.0)],
        "hand.R": [(AY, 6.0)],
        "shoulder.L": [(AY, -3.0)],
        "upper_arm.L": [(AY, -22.0), (AX, -5.0)],
        "forearm.L": [(AY, -16.0)],
        "shield": [(AY, 4.0)],
        "thigh.R": [(AY, -16.0)],
        "shin.R": [(AY, 104.0)],
        "foot.R": [(AY, 78.0)],
        "thigh.L": [(AY, -12.0)],
        "shin.L": [(AY, 100.0)],
        "foot.L": [(AY, 78.0)],
    }
    if t < 0.20:
        return lerp_pose(rest, stagger, smooth(t / 0.20))
    if t < 0.72:
        return lerp_pose(stagger, fallen, smooth((t - 0.20) / 0.52))
    return lerp_pose(fallen, fallen, 0.0)


ACTIONS = [
    ("Idle", list(range(1, 49 + 1)), idle_pose, True),
    ("Walk", list(range(1, 25 + 1)), walk_pose, True),
    ("Attack", list(range(1, 25 + 1)), attack_pose, False),
    ("Hit", list(range(1, 13 + 1)), hit_pose, False),
    ("Death", list(range(1, 31 + 1)), death_pose, False),
]


# ---------------------------------------------------------------- export ----
def main():
    clean_scene()
    body = import_body()
    rig = build_armature()
    print("[rig] body verts:", len(body.data.vertices), "polys:", len(body.data.polygons))

    W = build_weights(body, rig)
    from collections import Counter
    cnt = Counter()
    for d in W:
        for k, w in d.items():
            if w > 0.5:
                cnt[k] += 1
    print("[rig] dominant weights:", dict(sorted(cnt.items())))
    apply_weights(body, W, 4)

    # parent mesh to armature
    body.parent = rig
    mod = body.modifiers.new("Armature", "ARMATURE")
    mod.object = rig
    mod.use_vertex_groups = True

    # parent modifiers should already exist from auto weight op
    rig.animation_data_clear()
    for name, frames, fn, loop in ACTIONS:
        act = make_action(rig, name, frames, fn, loop=loop)
        ground_clamp(rig, body, act, frames)
        print(f"[anim] {name}: {frames[0]}..{frames[-1]}")
        rig.animation_data.action = act
    # leave Walk active for preview
    rig.animation_data.action = bpy.data.actions.get("Walk")
    bpy.context.scene.frame_end = 25

    bpy.ops.wm.save_as_mainfile(filepath=OUT_BLEND)
    print("[out] saved", OUT_BLEND)

    # export GLB
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=OUT_GLB,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_anim_single_armature=True,
        export_force_sampling=True,
        export_optimize_animation_size=False,
        export_skins=True,
        export_def_bones=False,
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=True,
        export_morph=False,
        export_materials="EXPORT",
        export_yup=True,
    )
    print("[out] exported", OUT_GLB)


if __name__ == "__main__":
    main()
