#!/usr/bin/env python3
"""Normalise Sketchfab batch 2/3 models for ZCorpse v1.12.0.

Reads the raw downloads under models/swap_src, and writes clean,
game-ready GLBs to models/swap/:

  * real-world metres (explicit per-model scale),
  * ground origin (AABB min-y at 0, or the wheel bottoms for vehicles),
  * consistent facing (front toward +Z),
  * centred on the XZ origin,
  * multi-piece kits split into per-piece GLBs (one subtree per file),
  * unreferenced meshes / baked-scene ballast dropped AND repacked out
    of the binary, so the output files are actually smaller,
  * animations dropped (the game never plays them; cops stand T-posed),
  * optional flat-colour recolour by material name (Playto memorial).

Every output is re-loaded and verified (AABB grounded + centred,
triangle count) before it is reported. Run:

  python3 tools/normalize_models.py            # whole manifest
  python3 tools/normalize_models.py sba_station  # one entry

Manifest entries: out, src (glob under models/swap_src), keep (node
names to keep, null = whole model), drop (node names to remove),
scale (float or [sx, sy, sz]), rot (rx, ry, rz degrees, R = Ry*Rx*Rz),
ground_y (post-rotation, pre-scale Y that must sit at 0; null = AABB
min), recolor ({material name: [r, g, b, a]}).
"""
import copy
import glob
import json
import math
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
SRC = ROOT / "models" / "swap_src"
OUT = ROOT / "models" / "swap"

sys.path.insert(0, str(HERE))
from measure_models import load_gltf, node_matrix, mat_mul, mat_apply  # noqa: E402


# ---------------------------------------------------------------- matrices
def mat_identity():
    return [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]


def mat_translate(x, y, z):
    # Row-major (matches measure_models mat_mul/mat_apply): translation
    # at indices 3, 7, 11. Converted to column-major on write.
    return [1, 0, 0, x, 0, 1, 0, y, 0, 0, 1, z, 0, 0, 0, 1]


def mat_scale(sx, sy, sz):
    return [sx, 0, 0, 0, 0, sy, 0, 0, 0, 0, sz, 0, 0, 0, 0, 1]


def mat_rot_x(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [1, 0, 0, 0, 0, c, -s, 0, 0, s, c, 0, 0, 0, 0, 1]


def mat_rot_y(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [c, 0, s, 0, 0, 1, 0, 0, -s, 0, c, 0, 0, 0, 0, 1]


def mat_rot_z(deg):
    r = math.radians(deg)
    c, s = math.cos(r), math.sin(r)
    return [c, -s, 0, 0, s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]


def euler_matrix(rx, ry, rz):
    # R = Ry * Rx * Rz
    return mat_mul(mat_rot_y(ry), mat_mul(mat_rot_x(rx), mat_rot_z(rz)))


def to_gltf_matrix(m):
    """Row-major internal matrix -> column-major glTF array."""
    return [m[j * 4 + i] for i in range(4) for j in range(4)]


# ---------------------------------------------------------------- glTF load
def load_doc(path):
    """Return (doc, buffers) where buffers is a list of bytes objects."""
    data = Path(path).read_bytes()
    if data[:4] == b"glTF":
        (magic, version, length) = struct.unpack("<III", data[:12])
        (clen, ctype) = struct.unpack("<II", data[12:20])
        doc = json.loads(data[20:20 + clen])
        off = 20 + clen
        buffers = []
        if off < len(data):
            (blen, btype) = struct.unpack("<II", data[off:off + 8])
            buffers.append(data[off + 8:off + 8 + blen])
        return doc, buffers
    doc = json.loads(data)
    buffers = []
    base = Path(path).parent
    for b in doc.get("buffers", []):
        uri = b.get("uri", "")
        if uri.startswith("data:"):
            raise SystemExit(f"embedded data-uri buffer unsupported: {path}")
        buffers.append((base / uri).read_bytes())
    return doc, buffers


def world_matrices(doc):
    """Node index -> world matrix (scene roots accumulate)."""
    nodes = doc.get("nodes", [])
    out = {}
    ident = mat_identity()
    scenes = doc.get("scenes", [])
    roots = scenes[doc.get("scene", 0)].get("nodes", []) if scenes else []

    def walk(ni, parent):
        m = mat_mul(parent, node_matrix(nodes[ni]))
        out[ni] = m
        for ch in nodes[ni].get("children", []):
            walk(ch, m)

    for r in roots:
        walk(r, ident)
    return out


_COMP_FMT = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2), 5123: ("H", 2),
             5125: ("I", 4), 5126: ("f", 4)}
_COMP_COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4,
               "MAT3": 9, "MAT4": 16}


def decode_accessor(doc, buffers, acc_idx):
    """Decode an accessor to a flat list of numbers (row-major for MAT4)."""
    acc = doc["accessors"][acc_idx]
    bv = doc["bufferViews"][acc["bufferView"]]
    comp = acc["componentType"]
    fmt, csize = _COMP_FMT[comp]
    ncomp = _COMP_COUNT[acc["type"]]
    stride = bv.get("byteStride") or csize * ncomp
    base = bv.get("byteOffset", 0) + acc.get("byteOffset", 0)
    raw = buffers[bv.get("buffer", 0)]
    normalized = bool(acc.get("normalized", False))
    out = []
    for i in range(acc["count"]):
        vals = struct.unpack_from("<" + fmt * ncomp, raw, base + i * stride)
        if normalized:
            if comp == 5120:      # BYTE
                out.extend(max(-1.0, v / 127.0) for v in vals)
            elif comp == 5121:    # UNSIGNED_BYTE
                out.extend(v / 255.0 for v in vals)
            elif comp == 5122:    # SHORT
                out.extend(max(-1.0, v / 32767.0) for v in vals)
            elif comp == 5123:    # UNSIGNED_SHORT
                out.extend(v / 65535.0 for v in vals)
            else:
                out.extend(float(v) for v in vals)
        else:
            out.extend(vals)
    return out


def skinned_aabb(doc, buffers, node_idx, wm):
    """True world AABB of a skinned mesh node: apply joint skinning per
    vertex (worldPos = sum w * jointWorld * inverseBind * v). Returns
    (mn, mx) or None when the node has no skin / no JOINTS_0 data."""
    nodes, meshes = doc.get("nodes", []), doc.get("meshes", [])
    n = nodes[node_idx]
    if "skin" not in n or "mesh" not in n:
        return None
    skin = doc["skins"][n["skin"]]
    joints = skin["joints"]
    ibm = decode_accessor(doc, buffers, skin["inverseBindMatrices"])
    # joint matrix (row-major): jointWorld * inverseBind (transposed).
    jmats = []
    for ji, j in enumerate(joints):
        ib = [ibm[ji * 16 + k * 4 + r] for r in range(4) for k in range(4)]
        jmats.append(mat_mul(wm[j], ib))
    mesh = meshes[n["mesh"]]
    mn = [math.inf] * 3
    mx = [-math.inf] * 3
    found = False
    for prim in mesh.get("primitives", []):
        attrs = prim.get("attributes", {})
        if "JOINTS_0" not in attrs or "WEIGHTS_0" not in attrs:
            continue
        pos = decode_accessor(doc, buffers, attrs["POSITION"])
        jts = decode_accessor(doc, buffers, attrs["JOINTS_0"])
        wts = decode_accessor(doc, buffers, attrs["WEIGHTS_0"])
        nverts = len(pos) // 3
        for vi in range(nverts):
            p = (pos[vi * 3], pos[vi * 3 + 1], pos[vi * 3 + 2])
            acc = [0.0, 0.0, 0.0]
            for k in range(4):
                w = wts[vi * 4 + k]
                if w == 0:
                    continue
                j = int(jts[vi * 4 + k])
                q = mat_apply(jmats[j], p)
                acc[0] += w * q[0]
                acc[1] += w * q[1]
                acc[2] += w * q[2]
            for i in range(3):
                mn[i] = min(mn[i], acc[i])
                mx[i] = max(mx[i], acc[i])
            found = True
    return (mn, mx) if found else None


def aabb_of(doc, buffers, node_set):
    """World-space AABB of the given node indices (skinning-aware)."""
    nodes, meshes, accs = doc.get("nodes", []), doc.get("meshes", []), doc["accessors"]
    wm = world_matrices(doc)
    mn = [math.inf] * 3
    mx = [-math.inf] * 3
    found = False
    for ni in node_set:
        n = nodes[ni]
        if "mesh" not in n:
            continue
        mesh = meshes[n["mesh"]]
        m = wm[ni]
        sk = skinned_aabb(doc, buffers, ni, wm) if "skin" in n else None
        if sk is not None:
            for i in range(3):
                mn[i] = min(mn[i], sk[0][i])
                mx[i] = max(mx[i], sk[1][i])
            found = True
            continue
        for prim in mesh.get("primitives", []):
            pos = accs[prim["attributes"]["POSITION"]]
            lo, hi = pos["min"], pos["max"]
            if pos.get("normalized", False):
                comp = pos.get("componentType")
                denom = {5120: 127.0, 5121: 255.0, 5122: 32767.0, 5123: 65535.0}.get(comp)
                if denom:
                    def _dnorm(v):
                        v = float(v)
                        if -1.5 <= v <= 1.5:
                            return v
                        return max(-1.0, v / denom) if comp in (5120, 5122) else v / denom
                    lo = [_dnorm(v) for v in lo]
                    hi = [_dnorm(v) for v in hi]
            for cx in (lo[0], hi[0]):
                for cy in (lo[1], hi[1]):
                    for cz in (lo[2], hi[2]):
                        p = mat_apply(m, (cx, cy, cz))
                        for i in range(3):
                            mn[i] = min(mn[i], p[i])
                            mx[i] = max(mx[i], p[i])
            found = True
    if not found:
        raise SystemExit("no mesh geometry in kept nodes")
    return mn, mx


def subtree_nodes(doc, root_idx):
    nodes = doc.get("nodes", [])
    out = []
    stack = [root_idx]
    while stack:
        ni = stack.pop()
        out.append(ni)
        stack.extend(nodes[ni].get("children", []))
    return out


def find_nodes(doc, name):
    return [i for i, n in enumerate(doc.get("nodes", [])) if n.get("name") == name]


def tris_of(doc, node_set):
    nodes, meshes, accs = doc.get("nodes", []), doc.get("meshes", []), doc["accessors"]
    total = 0
    seen = set()
    for ni in node_set:
        n = nodes[ni]
        if "mesh" in n and n["mesh"] not in seen:
            seen.add(n["mesh"])
            for prim in meshes[n["mesh"]].get("primitives", []):
                if "indices" in prim:
                    total += accs[prim["indices"]]["count"] // 3
                else:
                    total += accs[prim["attributes"]["POSITION"]]["count"] // 3
    return total


# ---------------------------------------------------------------- repack
def sniff_mime(data: bytes) -> str:
    """Image mimeType from magic bytes (glTF requires mimeType on every
    bufferView image; URI images often omit it, and embedding one without
    adding it makes the GLB un-importable in Godot)."""
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return "image/png"
    if data[:3] == b"\xff\xd8\xff":
        return "image/jpeg"
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return "image/webp"
    raise SystemExit("embedded image with unknown format (no mimeType)")


def repack(doc, buffers, src_dir, keep_meshes, keep_images):
    """Rebuild buffers/bufferViews/accessors/images from kept data.

    Copies at bufferView granularity (preserves byteStride), embeds
    external texture files, and drops everything unreferenced.
    Returns (new_doc, new_bin_bytes).
    """
    accs = doc.get("accessors", [])
    bvs = doc.get("bufferViews", [])
    # Which bufferViews survive: those referenced by kept accessors or
    # kept images (bufferView images only; URI images get embedded).
    keep_bv = set()
    for ai, a in enumerate(accs):
        if a.get("bufferView") is not None:
            keep_bv.add(a["bufferView"])
    images = doc.get("images", [])
    img_bytes = {}  # image idx -> bytes (for URI images)
    for ii, im in enumerate(images):
        if ii not in keep_images:
            continue
        if im.get("bufferView") is not None:
            keep_bv.add(im["bufferView"])
        elif im.get("uri"):
            p = src_dir / im["uri"]
            if not p.exists():
                raise SystemExit(f"texture missing: {p}")
            img_bytes[ii] = p.read_bytes()
    # Accessors: keep only those referenced by kept meshes or skins.
    # (Caller prunes meshes first; skins keep their inverseBindMatrices.)
    keep_acc = set()
    for mi in keep_meshes:
        for prim in doc["meshes"][mi].get("primitives", []):
            for ai in prim.get("attributes", {}).values():
                keep_acc.add(ai)
            if "indices" in prim:
                keep_acc.add(prim["indices"])
            for tgt in prim.get("targets", []):
                for ai in tgt.values():
                    keep_acc.add(ai)
    for sk in doc.get("skins", []):
        if sk.get("inverseBindMatrices") is not None:
            keep_acc.add(sk["inverseBindMatrices"])
    for a in accs:
        if a.get("sparse") is not None:
            raise SystemExit("sparse accessor unsupported, refusing to guess")
    # Build the new binary: kept bufferViews first (in original order),
    # then embedded URI images.
    new_bin = bytearray()
    bv_map = {}  # old bufferView idx -> new idx
    new_bvs = []
    for bvi in sorted(keep_bv):
        bv = bvs[bvi]
        src = buffers[bv.get("buffer", 0)]
        start = bv.get("byteOffset", 0)
        data = src[start:start + bv["byteLength"]]
        if len(data) != bv["byteLength"]:
            raise SystemExit(f"bufferView {bvi} overruns its buffer")
        while len(new_bin) % 4:
            new_bin.append(0)
        off = len(new_bin)
        new_bin.extend(data)
        nbv = dict(bv)
        nbv["buffer"] = 0
        nbv["byteOffset"] = off
        bv_map[bvi] = len(new_bvs)
        new_bvs.append(nbv)
    # Embedded images become new bufferViews.
    img_bv = {}
    for ii, data in img_bytes.items():
        while len(new_bin) % 4:
            new_bin.append(0)
        off = len(new_bin)
        new_bin.extend(data)
        img_bv[ii] = len(new_bvs)
        new_bvs.append({"buffer": 0, "byteOffset": off, "byteLength": len(data)})
    # Rewrite accessors (bufferView remap; drop the rest).
    acc_map = {}
    new_accs = []
    for ai, a in enumerate(accs):
        if ai not in keep_acc:
            continue
        na = dict(a)
        if na.get("bufferView") is not None:
            na["bufferView"] = bv_map[na["bufferView"]]
        acc_map[ai] = len(new_accs)
        new_accs.append(na)
    return new_bvs, new_accs, acc_map, bv_map, img_bv, bytes(new_bin)


# ---------------------------------------------------------------- build
def build_output(src_path, entry):
    doc, buffers = load_doc(src_path)
    src_dir = Path(src_path).parent
    nodes = doc.get("nodes", [])
    # --- resolve keep / drop -------------------------------------------
    drop_set = set()
    for name in entry.get("drop", []):
        hits = find_nodes(doc, name)
        if not hits:
            raise SystemExit(f"{entry['out']}: drop node not found: {name!r}")
        for h in hits:
            drop_set.update(subtree_nodes(doc, h))
    keep_names = entry.get("keep")
    if keep_names is None:
        scenes = doc.get("scenes", [])
        roots = scenes[doc.get("scene", 0)].get("nodes", []) if scenes else []
        keep_roots = list(roots)
        keep_set = set()
        for r in roots:
            keep_set.update(subtree_nodes(doc, r))
    else:
        keep_roots = []
        keep_set = set()
        for name in keep_names:
            hits = find_nodes(doc, name)
            if not hits:
                raise SystemExit(f"{entry['out']}: keep node not found: {name!r}")
            if len(hits) > 1:
                print(f"  WARN {entry['out']}: keep {name!r} matches {len(hits)} nodes, keeping all")
            for h in hits:
                keep_roots.append(h)
                keep_set.update(subtree_nodes(doc, h))
    keep_set -= drop_set
    keep_roots = [r for r in keep_roots if r in keep_set]
    if not keep_roots:
        raise SystemExit(f"{entry['out']}: nothing kept")
    # --- geometry stats before normalising ------------------------------
    mn, mx = aabb_of(doc, buffers, keep_set)
    tris = tris_of(doc, keep_set)
    # --- normalize transform -------------------------------------------
    scale = entry.get("scale", 1.0)
    if isinstance(scale, (int, float)):
        sx = sy = sz = float(scale)
    else:
        sx, sy, sz = (float(v) for v in scale)
    rx, ry, rz = (float(v) for v in entry.get("rot", [0, 0, 0]))
    rs = mat_mul(euler_matrix(rx, ry, rz), mat_scale(sx, sy, sz))
    # AABB of the 8 corners after R*S.
    corners = []
    for cx in (mn[0], mx[0]):
        for cy in (mn[1], mx[1]):
            for cz in (mn[2], mx[2]):
                corners.append(mat_apply(rs, (cx, cy, cz)))
    a2mn = [min(c[i] for c in corners) for i in range(3)]
    a2mx = [max(c[i] for c in corners) for i in range(3)]
    gy = entry.get("ground_y")
    ground = (gy * sy) if gy is not None else a2mn[1]
    tx = -(a2mn[0] + a2mx[0]) / 2.0
    ty = -ground
    tz = -(a2mn[2] + a2mx[2]) / 2.0
    norm = mat_mul(mat_translate(tx, ty, tz), rs)
    # --- remap nodes -----------------------------------------------------
    wm = world_matrices(doc)
    old_to_new = {}
    new_nodes = []
    for oi in sorted(keep_set):
        old_to_new[oi] = len(new_nodes)
        n = dict(nodes[oi])
        n.pop("children", None)
        n.pop("translation", None)
        n.pop("rotation", None)
        n.pop("scale", None)
        if oi in keep_roots:
            # Re-root: carry the accumulated world matrix.
            # (glTF matrices are column-major; wm is row-major.)
            n["matrix"] = to_gltf_matrix(wm[oi])
        else:
            # Keep the original local transform.
            o = nodes[oi]
            if "matrix" in o:
                n["matrix"] = list(o["matrix"])
            else:
                if "translation" in o:
                    n["translation"] = list(o["translation"])
                if "rotation" in o:
                    n["rotation"] = list(o["rotation"])
                if "scale" in o:
                    n["scale"] = list(o["scale"])
        new_nodes.append(n)
    for oi, ni in old_to_new.items():
        kids = [old_to_new[c] for c in nodes[oi].get("children", []) if c in old_to_new]
        if kids:
            new_nodes[ni]["children"] = kids
    # --- meshes / materials ---------------------------------------------
    keep_meshes = set()
    for oi in keep_set:
        if "mesh" in nodes[oi]:
            keep_meshes.add(nodes[oi]["mesh"])
    mesh_map = {}
    new_meshes = []
    for mi in sorted(keep_meshes):
        mesh_map[mi] = len(new_meshes)
        new_meshes.append(copy.deepcopy(doc["meshes"][mi]))
    for ni, n in enumerate(new_nodes):
        if "mesh" in n:
            n["mesh"] = mesh_map[n["mesh"]]
    keep_mats = set()
    for m in new_meshes:
        for prim in m.get("primitives", []):
            if "material" in prim:
                keep_mats.add(prim["material"])
    mat_map = {}
    new_mats = []
    for mi in sorted(keep_mats):
        mat_map[mi] = len(new_mats)
        new_mats.append(copy.deepcopy(doc["materials"][mi]))
    for m in new_meshes:
        for prim in m.get("primitives", []):
            if "material" in prim:
                prim["material"] = mat_map[prim["material"]]
    # --- skins ------------------------------------------------------------
    # Rebuild skin index map: old skin idx -> new idx (or drop the skin
    # when any joint was pruned away).
    skin_map = {}
    kept_skins = []
    for si, sk in enumerate(doc.get("skins", [])):
        joints = sk.get("joints", [])
        if joints and all(j in old_to_new for j in joints):
            skin_map[si] = len(kept_skins)
            kept_skins.append(si)
    new_skins = []
    for si in kept_skins:
        sk = copy.deepcopy(doc["skins"][si])
        sk["joints"] = [old_to_new[j] for j in sk["joints"]]
        if "skeleton" in sk and sk["skeleton"] in old_to_new:
            sk["skeleton"] = old_to_new[sk["skeleton"]]
        new_skins.append(sk)
    for ni, n in enumerate(new_nodes):
        if "skin" in n:
            n["skin"] = skin_map[n["skin"]] if n["skin"] in skin_map else None
            if n["skin"] is None:
                del n["skin"]
    # --- textures / images -------------------------------------------------
    keep_tex = set()
    for m in new_mats:
        def scan(d):
            if isinstance(d, dict):
                if "index" in d and set(d.keys()) <= {"index", "texCoord", "extensions", "extras"}:
                    keep_tex.add(d["index"])
                for v in d.values():
                    scan(v)
            elif isinstance(d, list):
                for v in d:
                    scan(v)
        scan(m)
    keep_images = set()
    new_texs = []
    tex_map = {}
    for ti in sorted(keep_tex):
        t = doc["textures"][ti]
        tex_map[ti] = len(new_texs)
        nt = dict(t)
        if "source" in t:
            keep_images.add(t["source"])
        new_texs.append(nt)
    # --- recolour -----------------------------------------------------------
    for name, rgba in entry.get("recolor", {}).items():
        hit = False
        for m in new_mats:
            if m.get("name") == name:
                pbr = m.setdefault("pbrMetallicRoughness", {})
                pbr["baseColorFactor"] = [float(v) for v in rgba]
                pbr.pop("baseColorTexture", None)
                hit = True
        if not hit:
            raise SystemExit(f"{entry['out']}: recolor material not found: {name!r}")
    # --- repack binary ------------------------------------------------------
    # Temporarily put pruned meshes/materials into the doc for repack.
    doc2 = copy.deepcopy(doc)
    doc2["meshes"] = new_meshes
    doc2["materials"] = new_mats
    new_bvs, new_accs, acc_map, bv_map, img_bv, new_bin = repack(
        doc2, buffers, src_dir, set(range(len(new_meshes))), keep_images)
    # Remap accessor indices inside meshes + skins.
    for m in new_meshes:
        for prim in m.get("primitives", []):
            for k, ai in list(prim.get("attributes", {}).items()):
                prim["attributes"][k] = acc_map[ai]
            if "indices" in prim:
                prim["indices"] = acc_map[prim["indices"]]
            for tgt in prim.get("targets", []):
                for k, ai in list(tgt.items()):
                    tgt[k] = acc_map[ai]
    for sk in new_skins:
        if sk.get("inverseBindMatrices") is not None:
            sk["inverseBindMatrices"] = acc_map[sk["inverseBindMatrices"]]
    # Images: rebuild with new bufferViews / embedded data.
    new_images = []
    img_map = {}
    for ii in sorted(keep_images):
        im = dict(doc["images"][ii])
        img_map[ii] = len(new_images)
        if ii in img_bv:
            im["bufferView"] = img_bv[ii]
            im.pop("uri", None)
        elif im.get("bufferView") is not None:
            im["bufferView"] = bv_map[im["bufferView"]]
        # A bufferView image MUST carry a mimeType (glTF spec; Godot's
        # importer rejects the file otherwise). URI images don't need
        # one, so embedding one can leave it missing — sniff it.
        if im.get("bufferView") is not None and not im.get("mimeType"):
            bv = new_bvs[im["bufferView"]]
            off = bv.get("byteOffset", 0)
            im["mimeType"] = sniff_mime(new_bin[off:off + bv["byteLength"]])
        new_images.append(im)
    for t in new_texs:
        if "source" in t:
            t["source"] = img_map[t["source"]]
    for m in new_mats:
        def rescan(d):
            if isinstance(d, dict):
                if "index" in d and set(d.keys()) <= {"index", "texCoord", "extensions", "extras"}:
                    d["index"] = tex_map[d["index"]]
                for v in d.values():
                    rescan(v)
            elif isinstance(d, list):
                for v in d:
                    rescan(v)
        rescan(m)
    # --- assemble -----------------------------------------------------------
    wrapper = {"name": "Normalized", "matrix": to_gltf_matrix(norm),
               "children": [old_to_new[r] for r in keep_roots]}
    out_nodes = new_nodes + [wrapper]
    out_doc = {
        "asset": {"version": "2.0", "generator": "zcorpse-normalize-models v1.12.0"},
        "scene": 0,
        "scenes": [{"nodes": [len(new_nodes)]}],
        "nodes": out_nodes,
        "meshes": new_meshes,
        "materials": new_mats,
        "accessors": new_accs,
        "bufferViews": new_bvs,
        "buffers": [{"byteLength": len(new_bin)}],
    }
    if new_skins:
        out_doc["skins"] = new_skins
    if new_texs:
        out_doc["textures"] = new_texs
    if new_images:
        out_doc["images"] = new_images
    if doc.get("samplers"):
        out_doc["samplers"] = doc["samplers"]
    for key in ("extensionsUsed", "extensionsRequired"):
        if doc.get(key):
            out_doc[key] = doc[key]
    if doc.get("extensions"):
        out_doc["extensions"] = doc["extensions"]
    return out_doc, new_bin, {"tris": tris, "src_size": [round(mx[i] - mn[i], 2) for i in range(3)],
                              "src_min": [round(v, 2) for v in mn],
                              "meshes": len(new_meshes), "nodes": len(out_nodes)}


def write_glb(doc, bin_bytes, out_path):
    js = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    while len(js) % 4:
        js += b" "
    pad = (-len(bin_bytes)) % 4 if bin_bytes else 0
    total = 12 + 8 + len(js) + (8 + len(bin_bytes) + pad if bin_bytes else 0)
    hdr = struct.pack("<III", 0x46546C67, 2, total)
    out = bytearray(hdr)
    out += struct.pack("<II", len(js), 0x4E4F534A)
    out += js
    if bin_bytes:
        out += struct.pack("<II", len(bin_bytes) + pad, 0x004E4942)
        out += bin_bytes
        out += b"\x00" * pad
    Path(out_path).write_bytes(bytes(out))


def verify(out_path, entry):
    """Re-load the written GLB and check the normalisation contract."""
    doc, bin_bytes = load_gltf(str(out_path))
    nodes = doc.get("nodes", [])
    scenes = doc.get("scenes", [])
    roots = scenes[doc.get("scene", 0)].get("nodes", []) if scenes else []
    keep = set()
    for r in roots:
        keep.update(subtree_nodes(doc, r))
    mn, mx = aabb_of(doc, [bin_bytes], keep)
    size = [mx[i] - mn[i] for i in range(3)]
    cx = (mn[0] + mx[0]) / 2.0
    cz = (mn[2] + mx[2]) / 2.0
    problems = []
    if abs(mn[1]) > 0.02:
        problems.append(f"min-y {mn[1]:.3f} != 0")
    if abs(cx) > 0.05 or abs(cz) > 0.05:
        problems.append(f"not centred: cx={cx:.3f} cz={cz:.3f}")
    if max(size) > 80:
        problems.append(f"suspiciously large: {size}")
    return {"size": [round(v, 2) for v in size], "min": [round(v, 2) for v in mn],
            "max": [round(v, 2) for v in mx], "tris": tris_of(doc, keep),
            "problems": problems}


# ---------------------------------------------------------------- manifest
# Sources are resolved by glob under models/swap_src (fail on 0 or >1 hit).
MANIFEST = [
    # --- police ------------------------------------------------------------
    {"out": "police_station_sba", "src": "*police_station_3d_building*/scene.gltf", "scale": 2.4},
    {"out": "police_station_mrone", "src": "*neighbourhood_police_station_generic*/scene.gltf",
     "keep": ["PoliceStation_46"], "drop": ["PoliceCar_13", "PoliceCar.001_26"],
     "scale": 0.25, "rot": [0, 90, 0]},
    {"out": "police_station_vinish", "src": "*small-town-police-station*/*.glb", "scale": 0.37},
    {"out": "cop_cruiser_murphy", "src": "*murphy_92_cop_cruiser_-_low_poly_model*/scene.gltf",
     "scale": 1.0, "rot": [0, -90, 0]},
    {"out": "cop_cruiser_andrew_a", "src": "*-3-low_poly_police_car/scene.gltf",
     "keep": ["PoliceCar", "Glass", "Wheels", "SteeringWheel"], "scale": 0.75},
    {"out": "cop_cruiser_andrew_b", "src": "*-3-low_poly_police_car/scene.gltf",
     "keep": ["PoliceCar1", "Glass2", "Wheels2"], "scale": 0.75},
    {"out": "cop_car_vuena", "src": "*low_poly_police_car_-_wheels_separate_free*/scene.gltf", "scale": 1.0},
    {"out": "cop_psx_1", "src": "*cop_character_psx_style*/scene.gltf",
     "keep": ["metarig"]},
    {"out": "cop_psx_2", "src": "*cop_character_psx_style*/scene.gltf",
     "keep": ["metarig.001"]},
    {"out": "cop_psx_3", "src": "*cop_character_psx_style*/scene.gltf",
     "keep": ["metarig.002"]},
    {"out": "cop_mixamo", "src": "*police_man_from_the_u.s.a._t-pose_rig_mixamo*/scene.gltf"},
    # --- gas stations --------------------------------------------------------
    {"out": "gas_station_monks", "src": "*monks_gas_station_after_the_zombies_left*/*.glb", "scale": 0.45},
    {"out": "gas_station_vidonis", "src": "*low_poly_gas_station*/scene.gltf", "scale": 0.5},
    {"out": "gas_station_small", "src": "*3_unique_game-ready_buildings*/*.glb",
     "keep": ["small gas station"], "scale": 1.0},
    # --- schools -------------------------------------------------------------
    {"out": "school_abandoned", "src": "*abandoned_school*/scene.gltf",
     "keep": ["building.002"], "scale": 0.55},
    {"out": "school_court", "src": "*abandoned_school*/scene.gltf",
     "keep": ["basketball_court"], "scale": 0.5},
    {"out": "school_myrne", "src": "*school_in_myrne_mykolaiv_oblast_ukraine*/scene.gltf", "scale": 1.0},
    {"out": "schoolhouse_knjaq", "src": "*3_unique_game-ready_buildings*/*.glb",
     "keep": ["schoolhouse N7"], "scale": 1.0},
    # --- civic ---------------------------------------------------------------
    {"out": "library", "src": "*public_library_and_apartment_building*/scene.gltf", "scale": 0.35},
    {"out": "town_hall", "src": "*low_poly_houses_pack*/scene.gltf",
     "keep": ["Ayuntamiento"], "scale": 0.8},
    {"out": "garage_townnet", "src": "*3_unique_game-ready_buildings*/*.glb",
     "keep": ["townnet-garage"], "scale": 1.0},
    {"out": "post_office_raja", "src": "*post_office_obj*/scene.gltf", "scale": 0.65},
    {"out": "post_office_gary", "src": "*gary_post_office*/scene.gltf", "scale": 0.25},
    {"out": "post_office_grimecent", "src": "*post_office_building*/scene.gltf", "scale": 0.3},
    # --- health --------------------------------------------------------------
    {"out": "hospital_vigneshwar", "src": "*low_poly_hospital_building*/scene.gltf", "scale": 0.65},
    {"out": "hospital_linus", "src": "*-9-hospital/scene.gltf", "scale": 1.2},
    {"out": "hospital_voxel", "src": "*voxel_hospital*/scene.gltf", "scale": 1.0},
    {"out": "hospital_props", "src": "*free_low-poly_hospital_and_clinic_props*/scene.gltf", "scale": 1.0},
    # --- shops ---------------------------------------------------------------
    {"out": "liquor_store", "src": "*liquor_store*/scene.gltf", "scale": 0.75},
    {"out": "general_store", "src": "*general-store-*/*.glb", "scale": 0.9},
    {"out": "subway_logo", "src": "*-21-subway/scene.gltf", "scale": 1.0},
    {"out": "subway_counter", "src": "*subway_sandwich_counter*/scene.gltf", "scale": 10.0},
    # --- churches ------------------------------------------------------------
    {"out": "church_gothic", "src": "*low_poly_medieval_gothic_church*/scene.gltf", "scale": 0.6},
    {"out": "church_handpainted", "src": "*hand_painted_church*/scene.gltf", "scale": 0.75},
    {"out": "church_modular", "src": "*low-poly_church_-_modular_kit*/scene.gltf", "scale": 35.0},
    {"out": "church_portuguese", "src": "*low_poly_portuguese_chapel*/scene.gltf", "scale": 1.0},
    # --- houses (vinish) -------------------------------------------------------
    {"out": "house_family", "src": "*family-house*/*.glb", "scale": 0.95},
    {"out": "house_modern", "src": "*modern-house*/*.glb", "scale": 0.95},
    {"out": "house_log_cabin", "src": "*log-cabin*/*.glb", "scale": 0.95},
    {"out": "house_stone_cottage", "src": "*stone-cottage*/*.glb", "scale": 1.0},
    {"out": "house_bungalow", "src": "*bungalow*/*.glb", "scale": 0.7},
    {"out": "house_townhouses", "src": "*townhouses*/*.glb", "scale": 0.65},
    {"out": "house_aframe", "src": "*a-frame-cabin*/*.glb", "scale": 0.9},
    {"out": "house_beach", "src": "*beach-house*/*.glb", "scale": 0.8},
    {"out": "house_villa", "src": "*mediterranean-villa*/*.glb", "scale": 0.55},
    {"out": "house_tiny", "src": "*tiny-house*/*.glb", "scale": 1.0},
    {"out": "house_container", "src": "*container-home*/*.glb", "scale": 1.0},
    {"out": "house_victorian", "src": "*victorian-house*/*.glb", "scale": 0.5},
    # --- houses (8-pack, BerBer0s) ---------------------------------------------
    {"out": "house_pack_1", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["house 1"], "scale": 0.015},
    {"out": "house_pack_2", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 2"], "scale": 0.015},
    {"out": "house_pack_3", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 3"], "scale": 0.015},
    {"out": "house_pack_4", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 4"], "scale": 0.015},
    {"out": "house_pack_5", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 5"], "scale": 0.015},
    {"out": "house_pack_6", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 6"], "scale": 0.015},
    {"out": "house_pack_7", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 7"], "scale": 0.015},
    {"out": "house_pack_8", "src": "*8_low_poly_house_pack*/scene.gltf", "keep": ["House 8"], "scale": 0.015},
    # --- vehicles --------------------------------------------------------------
    {"out": "truck_tow", "src": "*lightbody_90_md_tow_truck_-_low_poly_model*/scene.gltf",
     "scale": 1.0, "rot": [0, -90, 0]},
    {"out": "truck_pickup", "src": "*low_poly_pickup_truck*/scene.gltf", "scale": 1.4},
    {"out": "truck_box", "src": "*low-poly-box-truck*/*.glb", "scale": 3.0},
    {"out": "truck_blue", "src": "*blue_low_poly_truck*/scene.gltf", "scale": 1.0},
    {"out": "motorcycle_suzuki", "src": "*motorcycle_suzuki_sv650_low-poly*/scene.gltf", "scale": 1.15},
    {"out": "motorcycle_vintage", "src": "*low_poly_vintage_motorcycle*/scene.gltf",
     "scale": [0.43, 0.52, 1.0], "rot": [0, -90, 0]},
    {"out": "bicycle", "src": "*lowpoly-bike*/scene.gltf", "scale": 1.1, "rot": [0, -90, 0]},
    {"out": "rv_motorhome", "src": "*motorhome_rv*/scene.gltf", "scale": 1.15},
    {"out": "rv_camper", "src": "*spring_camper*/scene.gltf", "scale": 0.02},
    {"out": "mobile_single_wide", "src": "*single-wide-mobile-home-4-3-x-20-m*/*.glb", "scale": 0.9},
    {"out": "mobile_mint", "src": "*mobile-home-trailer*/*.glb", "scale": 5.0},
    # --- street ------------------------------------------------------------------
    {"out": "lamp_vinish", "src": "*street-lamp*/*.glb", "scale": 1.0},
    {"out": "lamp_double", "src": "*double_street_light__low_polygame_ready_-_free*/scene.gltf", "scale": 1.0},
    {"out": "traffic_light", "src": "*traffic-light*/*.glb", "scale": 1.0},
    {"out": "rail_bend_r", "src": "*modular_railway_section_part.2_derivative*/*.glb",
     "keep": ["rail_bent_30degR"], "scale": 1.0},
    {"out": "rail_bend_l", "src": "*modular_railway_section_part.2_derivative*/*.glb",
     "keep": ["rail_bent_30degL"], "scale": 1.0},
    {"out": "rail_straight_b", "src": "*modular_railway_section_part.1_derivative*/*.glb", "scale": 1.0},
    {"out": "rail_cross_straight", "src": "*modular_railway_section_part.3_derivative*/*.glb",
     "keep": ["rail_intersection_straight"], "scale": 1.0},
    {"out": "rail_cross_turn", "src": "*modular_railway_section_part.3_derivative*/*.glb",
     "keep": ["rail_intersection_turn"], "scale": 1.0},
    {"out": "rail_pbr_straight", "src": "*lowpoly_pbr_railroad_pack*/*.glb",
     "keep": ["Rails_1"], "scale": 0.01},
    {"out": "train_diesel", "src": "*lowpoly_pbr_railroad_pack*/*.glb",
     "keep": ["Disel_1"], "scale": 0.01},
    {"out": "train_freight", "src": "*lowpoly_pbr_railroad_pack*/*.glb",
     "keep": ["FreightWag_3"], "scale": 0.01},
    {"out": "train_passenger", "src": "*lowpoly_pbr_railroad_pack*/*.glb",
     "keep": ["PassWag_1"], "scale": 0.01},
    # --- nature --------------------------------------------------------------------
    {"out": "tree_pine", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Pine_Tree"], "scale": 1.0},
    {"out": "tree_pine2", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Pine_Tree2"], "scale": 1.0},
    {"out": "tree_oak", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Oak_Tree"], "scale": 1.0},
    {"out": "tree_oak2", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Oak_Tree2"], "scale": 1.0},
    {"out": "rock_small", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Stone_Small"], "scale": 1.0},
    {"out": "rock_big", "src": "*low-poly_nature_asset_pack*/scene.gltf", "keep": ["Stone_Big"], "scale": 1.0},
    {"out": "tree_simple_1", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["tree.001"], "scale": 1.0},
    {"out": "tree_simple_2", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["tree.005"], "scale": 1.0},
    {"out": "tree_simple_3", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["tree.010"], "scale": 1.0},
    {"out": "tree_simple_4", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["tree.015"], "scale": 1.0},
    {"out": "tree_simple_5", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["tree.020"], "scale": 1.0},
    {"out": "bush_simple_1", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["bush.001"], "scale": 1.0},
    {"out": "bush_simple_2", "src": "*simple_low_poly_trees_and_bushes*/scene.gltf", "keep": ["bush.004"], "scale": 1.0},
    # --- tower floor 2 (v1.13.0) ---------------------------------------------------
    {"out": "boardroom_table", "src": "*boardroom-table*/*.glb", "scale": 1.5},
    {"out": "office_bookshelf", "src": "*office-furniture-set*/*.glb", "keep": ["Armario"], "scale": 1.0},
    {"out": "office_desk", "src": "*office-furniture-set*/*.glb", "keep": ["Mesa"], "scale": 1.0},
    {"out": "office_coatstand", "src": "*office-furniture-set*/*.glb", "keep": ["Perchero"], "scale": 1.0},
    {"out": "office_chair", "src": "*office-furniture-set*/*.glb", "keep": ["Silla"], "scale": 1.0},
    # --- Floor 4 decor (Dec 10, 2026): Renend leather chair + Collings painting.
    # Chair source holds TWO chairs side by side; keep one subtree only.
    # Single chair raw 0.87 x 1.32 x 0.78 -> scale 0.85 gives ~0.74 x 1.12 x 0.66 m.
    {"out": "floor4_leather_chair", "src": "floor4-decor/renend-leather-office-chair.glb", "keep": ["SM_Sandalye_2_0"], "scale": 0.85},
    # Painting raw 1.14 x 0.84 x 0.05 m — already real-world size.
    {"out": "floor4_victorian_painting", "src": "floor4-decor/collings-victorian-framed-painting.glb", "scale": 1.0},
    # --- dachshunds ------------------------------------------------------------------
    {"out": "dog_tente007", "src": "*-28-dachshund/scene.gltf", "scale": 6.0},
    {"out": "dog_rajasree", "src": "*-29-low_poly_dachshund/scene.gltf", "scale": 0.25, "rot": [0, -90, 0]},
    {"out": "dog_playto", "src": "*30-model*/*.glb", "scale": 0.7,
     "recolor": {
         "coat": [0.28, 0.27, 0.30, 1.0],    # dapple slate grey-black back
         "dark": [0.06, 0.06, 0.07, 1.0],    # near-black patches
         "black": [0.01, 0.01, 0.01, 1.0],   # nose
     }},
    # --- tower floor 3 (v1.14.0, security) ----------------------------------------
    # Sources are in models/swap_src/ (committed in repo). Sizes tuned to
    # real-world metres for a 30x30 m security floor.
    # 54: cartoon camera (Jungle Jim) — big units, scaled down to wall-prop size.
    {"out": "security_camera", "src": "*54-cartoon_security_camera_animated*", "scale": 0.2},
    # 56: monitor bank (generic filename, identity by sequence) — source
    # was KHR_mesh_quantization (normalized SHORT); dequantized by
    # tools/dequantize_glb.py into dequant-56-monitor-bank.glb first.
    {"out": "security_monitor_bank", "src": "*dequant-56-monitor-bank*", "scale": 0.8},
    # 57: CCTV camera (generic filename, identity by sequence) — same.
    {"out": "security_cctv_camera", "src": "*dequant-57-cctv-camera*", "scale": 0.5},
    # 58: body scanner / walk-through arch (generic filename, identity by sequence).
    {"out": "security_body_scanner", "src": "*dequant-58-body-scanner*", "scale": 0.9},
    # 59: security turnstile (generic filename, identity by sequence).
    {"out": "security_turnstile", "src": "*dequant-59-turnstile*", "scale": 1.0},
    # 60: locker — already metre-scale.
    {"out": "security_locker", "src": "*60-locker*", "scale": 1.0},
    # 70: security light — already metre-scale.
    {"out": "security_light", "src": "*70-security-light*", "scale": 1.0},
    # --- race track (v1.16.0) -------------------------------------------------
    {"out": "track_straight", "src": "*71-race-track-straight*", "scale": 1.0},
    {"out": "track_curve", "src": "*72-race-track-curve*", "scale": 1.0},
    {"out": "track_banked_curve", "src": "*73-race-track-banked-curve*", "scale": 1.0},
    {"out": "track_chicane", "src": "*74-race-track-chicane*", "scale": 1.0},
    {"out": "track_start_finish", "src": "*75-race-track-start-finish*", "scale": 1.0},
    {"out": "track_loop", "src": "*76-race-track-loop*", "scale": 1.0},
    {"out": "track_jump_ramp", "src": "*77-race-track-jump-ramp*", "scale": 1.0},
    {"out": "track_slope", "src": "*78-race-track-slope*", "scale": 1.0},
    {"out": "track_bridge", "src": "*79-race-track-bridge*", "scale": 1.0},
    {"out": "track_crossroads", "src": "*81-race-track-crossroads*", "scale": 1.0},
    {"out": "track_tunnel", "src": "*82-race-track-tunnel*", "scale": 1.0},
    {"out": "track_checkpoint_arch", "src": "*83-race-checkpoint-arch*", "scale": 1.0},
    {"out": "track_grandstand", "src": "*84-race-grandstand*", "scale": 1.0},
    {"out": "track_pit_garage", "src": "*85-race-pit-garage*", "scale": 1.0},
    {"out": "track_pit_garage_block", "src": "*86-pit-garage-block*", "scale": 1.0},
    {"out": "track_start_finish_gantry", "src": "*87-start-finish-gantry*", "scale": 1.0},
    {"out": "track_covered_grandstand", "src": "*88-covered-race-grandstand*", "scale": 1.0},
    {"out": "track_control_tower", "src": "*89-race-control-tower*", "scale": 1.0},
    {"out": "track_tyre_stack", "src": "*dequant-90-tyre-stack*", "scale": 1.0},
    {"out": "track_flag_post", "src": "*dequant-91-flag-post*", "scale": 1.0},
    {"out": "track_gokart_gantry", "src": "*dequant-92-gokart-gantry*", "scale": 1.0},
    {"out": "track_kerb_section", "src": "*dequant-93-kerb-section*", "scale": 1.0},
    {"out": "track_bollard_cone", "src": "*dequant-94-bollard-cone*", "scale": 1.0},
    {"out": "track_apex_marker_cone", "src": "*dequant-95-apex-cone*", "scale": 1.0},
    # --- tower floor 5 monsters (v1.17.0) ------------------------------------
    {"out": "monster_skeleton", "src": "*0-skeleton_zombie*", "scale": 0.028},
    {"out": "monster_cage_skeleton", "src": "*61-low_poly_skeleton_in_cage*", "scale": 1.0},
    {"out": "monster_bones_set", "src": "*62-low-poly_stylized_bones*", "scale": 1.0},
    {"out": "monster_containment_cell", "src": "*63-containment-cell*", "scale": 1.0},
    {"out": "monster_stasis_tube", "src": "*64-stasis-tube*", "scale": 1.0},
    {"out": "monster_specimen_tank", "src": "*65-specimen-tank*", "scale": 1.0},
    {"out": "monster_specimen_rack", "src": "*66-specimen-rack*", "scale": 1.0},
    {"out": "monster_bone_warrior", "src": "*67-bone-warrior*", "scale": 1.0},
    # --- roof boss (v1.18.0) -------------------------------------------------
    {"out": "openclaw_robot", "src": "*53-low_poly_robot*", "scale": 1.0},
    # --- swap pass (v1.20.0) -------------------------------------------------
    {"out": "sanremo_70", "src": "*3-sanremo_70*", "scale": 1.0},
]


def _recolor_dog(out_doc):
    """Playto's dapple piebald: the Tiny House dog shares one 'coat'
    material across body/head/tail/legs, so flat recolour by material
    name cannot give tan face + white legs. Instead, duplicate the coat
    material per mesh group and tint each group: head+legs tan/white,
    body+tail dapple. Mesh order in the file: 0 body_coat, 1 body_dark,
    2 legs_coat, 3 head_coat, 4 head_black, 5 ears_dark, 6 collar,
    7 tail_coat, 8 tail_dark."""
    TAN = [0.75, 0.52, 0.28, 1.0]
    WHITE = [0.93, 0.92, 0.88, 1.0]
    DAPPLE = [0.28, 0.27, 0.30, 1.0]
    DARK = [0.06, 0.06, 0.07, 1.0]
    # Find the coat material index (already recoloured to DAPPLE by the
    # manifest) and clone it for the tan head and white legs.
    mats = out_doc["materials"]
    coat_idx = None
    for i, m in enumerate(mats):
        if m.get("name") == "coat":
            coat_idx = i
            break
    if coat_idx is None:
        raise SystemExit("dog_playto: coat material not found for per-part tint")
    tan_idx = len(mats)
    white_idx = len(mats) + 1
    tan = copy.deepcopy(mats[coat_idx])
    tan["name"] = "coat_tan"
    tan.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = TAN
    white = copy.deepcopy(mats[coat_idx])
    white["name"] = "coat_white"
    white.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = WHITE
    mats.extend([tan, white])
    # Remap by mesh position in the meshes array (file order preserved).
    if len(out_doc["meshes"]) != 9:
        raise SystemExit(f"dog_playto: expected 9 meshes, got {len(out_doc['meshes'])}")
    out_doc["meshes"][3]["primitives"][0]["material"] = tan_idx
    out_doc["meshes"][2]["primitives"][0]["material"] = white_idx
    # ears_dark (mesh 5) -> dapple-dark, tail_coat (7) already dapple.
    for i, m in enumerate(mats):
        if m.get("name") == "dark":
            m.setdefault("pbrMetallicRoughness", {})["baseColorFactor"] = DARK


def resolve_src(pattern):
    hits = sorted(glob.glob(str(SRC / pattern)))
    # Filter out the USDZ diagnostic extra and non-gltf files.
    hits = [h for h in hits if h.endswith((".gltf", ".glb"))]
    if len(hits) != 1:
        raise SystemExit(f"src pattern {pattern!r}: {len(hits)} hits: {hits}")
    return hits[0]


def main():
    only = sys.argv[1:] or None
    OUT.mkdir(parents=True, exist_ok=True)
    report = {}
    failed = 0
    for entry in MANIFEST:
        if only and entry["out"] not in only:
            continue
        src = resolve_src(entry["src"])
        print(f"== {entry['out']} <- {Path(src).name}")
        try:
            doc, bin_bytes, info = build_output(src, entry)
            if entry["out"] == "dog_playto":
                _recolor_dog(doc)
            out_path = OUT / (entry["out"] + ".glb")
            write_glb(doc, bin_bytes, out_path)
            v = verify(str(out_path), entry)
            info.update(v)
            info["src"] = str(Path(src).relative_to(ROOT))
            info["bytes"] = out_path.stat().st_size
            report[entry["out"]] = info
            status = "OK " if not v["problems"] else "WARN"
            print(f"   {status} size={v['size']} tris={v['tris']} bytes={info['bytes']}"
                  + (f" PROBLEMS: {v['problems']}" if v["problems"] else ""))
            if v["problems"]:
                failed += 1
        except SystemExit as e:
            print(f"   FAIL: {e}")
            failed += 1
        except Exception as e:
            import traceback
            traceback.print_exc()
            print(f"   FAIL: {e!r}")
            failed += 1
    rep_path = OUT / "_report.json"
    rep_path.write_text(json.dumps(report, indent=1))
    print(f"\n{len(report)} outputs, {failed} problems. Report: {rep_path}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
