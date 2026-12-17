#!/usr/bin/env python3
"""Convert a Warcraft Rumble blueprint STL into a game-ready low-poly GLB.
Usage: PYTHONPATH=/tmp/pylib_mesh python3 tools/convert_stl_to_glb.py in.stl out.glb [height] [faces]
Original STL axes: X sideways, Y up, Z front(+). Output: Y up, front faces +X.
Needs: trimesh fast-simplification numpy (pip install --target /tmp/pylib_mesh ...)
"""
import sys, os
import numpy as np
import trimesh
import fast_simplification

def main():
    src, dst = sys.argv[1], sys.argv[2]
    height = float(sys.argv[3]) if len(sys.argv) > 3 else 2.0
    target_faces = int(sys.argv[4]) if len(sys.argv) > 4 else 27000
    m = trimesh.load(src, force='mesh')
    v = np.asarray(m.vertices, dtype=np.float64).copy()
    x = v[:, 0].copy(); z = v[:, 2].copy()
    v[:, 0] = z; v[:, 2] = -x
    mn, mx = v.min(0), v.max(0)
    v[:, 0] -= (mn[0] + mx[0]) / 2
    v[:, 2] -= (mn[2] + mx[2]) / 2
    v[:, 1] -= mn[1]
    v *= height / (mx[1] - mn[1])
    reduction = max(0.0, 1.0 - target_faces / len(m.faces))
    pts, faces = fast_simplification.simplify(v, np.asarray(m.faces, dtype=np.int32), target_reduction=reduction)
    tm = trimesh.Trimesh(vertices=pts, faces=faces, process=True, maintain_order=True)
    tm.fix_normals()
    h = np.clip(pts[:, 1] / height, 0.0, 1.0)
    cols = np.zeros((len(pts), 4), dtype=np.uint8)
    cols[:, 0] = (130 + 60 * h).astype(np.uint8)
    cols[:, 1] = (160 + 50 * h).astype(np.uint8)
    cols[:, 2] = (205 + 35 * h).astype(np.uint8)
    cols[:, 3] = 255
    tm.visual = trimesh.visual.ColorVisuals(mesh=tm, vertex_colors=cols)
    tm.export(dst, include_normals=True)
    print(f"exported {dst} ({os.path.getsize(dst)} bytes, {len(faces)} faces)")

if __name__ == '__main__':
    main()
