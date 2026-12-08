#!/usr/bin/env python3
"""Measure glTF/GLB models: AABB (with node transforms), tri counts,
top-level nodes, materials. Pure stdlib — no trimesh/blender needed.

Usage: python3 measure_models.py <dir...>  (prints one line per model)
"""
import json, math, struct, sys
from pathlib import Path


def load_gltf(path):
    """Return (doc, bin_bytes) for a .glb or .gltf file."""
    data = Path(path).read_bytes()
    if path.endswith(".glb"):
        magic, ver, length = struct.unpack("<III", data[:12])
        assert magic == 0x46546C67, f"bad GLB magic in {path}"
        off = 12
        doc = None
        bin_bytes = b""
        while off < len(data):
            clen, ctype = struct.unpack("<II", data[off:off + 8])
            chunk = data[off + 8:off + 8 + clen]
            if ctype == 0x4E4F534A:
                doc = json.loads(chunk.decode("utf-8"))
            elif ctype == 0x004E4942:
                bin_bytes = chunk
            off += 8 + clen
        assert doc is not None, f"no JSON chunk in {path}"
        return doc, bin_bytes
    doc = json.loads(data)
    bin_bytes = b""
    # external .bin next to the .gltf
    for buf in doc.get("buffers", []):
        uri = buf.get("uri", "")
        if uri and not uri.startswith("data:"):
            bin_bytes = (Path(path).parent / uri).read_bytes()
    return doc, bin_bytes


def node_matrix(node):
    if "matrix" in node:
        # glTF matrices are column-major; convert to row-major for our math.
        m = node["matrix"]
        return [m[j * 4 + i] for i in range(4) for j in range(4)]
    t = node.get("translation", [0, 0, 0])
    r = node.get("rotation", [0, 0, 0, 1])
    s = node.get("scale", [1, 1, 1])
    x, y, z, w = r
    m = [[0.0] * 4 for _ in range(4)]
    m[0][0] = 1 - 2 * (y * y + z * z)
    m[0][1] = 2 * (x * y - z * w)
    m[0][2] = 2 * (x * z + y * w)
    m[1][0] = 2 * (x * y + z * w)
    m[1][1] = 1 - 2 * (x * x + z * z)
    m[1][2] = 2 * (y * z - x * w)
    m[2][0] = 2 * (x * z - y * w)
    m[2][1] = 2 * (y * z + x * w)
    m[2][2] = 1 - 2 * (x * x + y * y)
    for i in range(3):
        for j in range(3):
            m[i][j] *= s[j]
    m[0][3], m[1][3], m[2][3] = t
    m[3][3] = 1.0
    return [m[i][j] for i in range(4) for j in range(4)]


def mat_mul(a, b):
    out = [0.0] * 16
    for i in range(4):
        for j in range(4):
            out[i * 4 + j] = sum(a[i * 4 + k] * b[k * 4 + j] for k in range(4))
    return out


def mat_apply(m, p):
    x, y, z = p
    return (
        m[0] * x + m[1] * y + m[2] * z + m[3],
        m[4] * x + m[5] * y + m[6] * z + m[7],
        m[8] * x + m[9] * y + m[10] * z + m[11],
    )


def measure(path):
    doc, _bin = load_gltf(path)
    accessors = doc.get("accessors", [])
    meshes = doc.get("meshes", [])
    nodes = doc.get("nodes", [])
    scenes = doc.get("scenes", [])
    tris = 0
    for mesh in meshes:
        for prim in mesh.get("primitives", []):
            mode = prim.get("mode", 4)
            if mode != 4:
                continue
            idx = prim.get("indices")
            if idx is not None:
                tris += accessors[idx]["count"] // 3
            else:
                tris += accessors[prim["attributes"]["POSITION"]]["count"] // 3
    # world AABB: walk the scene node tree
    mn = [math.inf] * 3
    mx = [-math.inf] * 3
    ident = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]

    def visit(ni, parent_mat):
        node = nodes[ni]
        m = mat_mul(parent_mat, node_matrix(node))
        if "mesh" in node:
            mesh = meshes[node["mesh"]]
            for prim in mesh.get("primitives", []):
                pos = accessors[prim["attributes"]["POSITION"]]
                lo, hi = pos["min"], pos["max"]
                for cx in (lo[0], hi[0]):
                    for cy in (lo[1], hi[1]):
                        for cz in (lo[2], hi[2]):
                            p = mat_apply(m, (cx, cy, cz))
                            for i in range(3):
                                mn[i] = min(mn[i], p[i])
                                mx[i] = max(mx[i], p[i])
        for ch in node.get("children", []):
            visit(ch, m)

    roots = []
    if scenes:
        roots = scenes[doc.get("scene", 0)].get("nodes", [])
    else:
        roots = [i for i, n in enumerate(nodes) if "mesh" in n]
    for r in roots:
        visit(r, ident)
    size = [mx[i] - mn[i] for i in range(3)] if mn[0] != math.inf else [0, 0, 0]
    mats = [m.get("name", "?") for m in doc.get("materials", [])]
    root_names = [nodes[r].get("name", "?") for r in roots]
    return {
        "file": str(path),
        "tris": tris,
        "meshes": len(meshes),
        "nodes": len(nodes),
        "min": [round(v, 2) for v in mn] if mn[0] != math.inf else None,
        "max": [round(v, 2) for v in mx] if mn[0] != math.inf else None,
        "size": [round(v, 2) for v in size],
        "mats": mats,
        "roots": root_names,
    }


if __name__ == "__main__":
    for d in sys.argv[1:]:
        for p in sorted(Path(d).rglob("*")):
            if p.suffix.lower() in (".glb", ".gltf"):
                try:
                    r = measure(str(p))
                    print(f"{p.parent.name} :: {p.name}")
                    print(f"  tris={r['tris']} meshes={r['meshes']} nodes={r['nodes']} "
                          f"size={r['size']} min={r['min']} max={r['max']}")
                    print(f"  roots={r['roots']}")
                    print(f"  mats={r['mats']}")
                except Exception as e:
                    print(f"{p}: ERROR {e}")
