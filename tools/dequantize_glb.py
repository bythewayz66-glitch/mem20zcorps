#!/usr/bin/env python3
"""Dequantize a KHR_mesh_quantization GLB into plain-float GLB.

Sketchfab's converter writes POSITION/NORMAL accessors as normalized
SHORT/USHORT integers (KHR_mesh_quantization). Godot 4.7.2 cannot import
those, so the four security props (monitor bank, CCTV camera, body
scanner, turnstile) shipped as box placeholders in v1.14.0.

This script decodes every normalized integer accessor to FLOAT32 using
the plain glTF normalized rule (the same decode the repo's
tools/normalize_models.py uses for its AABB stats), recomputes the
accessor min/max from the decoded floats, and drops the
KHR_mesh_quantization extension. All other data (materials, nodes,
animations, other extensions such as KHR_materials_transmission,
images) is preserved byte-for-byte; decoded data is appended to the
binary blob and the accessors are repointed at new bufferViews.

Usage:
    python3 tools/dequantize_glb.py <in.glb> <out.glb>
"""
import struct
import sys

import numpy as np
from pygltflib import GLTF2

COMP = {
    5120: ("b", 1, 127),    # BYTE
    5121: ("B", 1, 255),    # UNSIGNED_BYTE
    5122: ("h", 2, 32767),  # SHORT
    5123: ("H", 2, 65535),  # UNSIGNED_SHORT
    5125: ("I", 4, None),   # UNSIGNED_INT
    5126: ("f", 4, None),   # FLOAT
}
NCOMP = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT2": 4, "MAT3": 9, "MAT4": 16}


def main(in_path, out_path):
    g = GLTF2().load(in_path)
    blob = bytearray(g.binary_blob())
    new_bvs = []
    n_decoded = 0
    for ai, acc in enumerate(g.accessors):
        if not acc.normalized:
            continue
        comp = acc.componentType
        if comp not in COMP or COMP[comp][2] is None:
            continue
        fmt, csize, denom = COMP[comp]
        ncomp = NCOMP[acc.type]
        bv = g.bufferViews[acc.bufferView]
        stride = bv.byteStride or (csize * ncomp)
        base = (bv.byteOffset or 0) + (acc.byteOffset or 0)
        dtype = np.dtype("<" + fmt)
        if stride == csize * ncomp:
            raw = np.frombuffer(bytes(blob), dtype=dtype,
                                count=acc.count * ncomp,
                                offset=base).reshape(acc.count, ncomp).copy()
        else:  # interleaved data: re-read with stride
            raw = np.empty((acc.count, ncomp), dtype=dtype)
            for i in range(acc.count):
                off = base + i * stride
                raw[i] = np.frombuffer(bytes(blob), dtype=dtype,
                                       count=ncomp, offset=off)
        if comp in (5120, 5122):  # signed: [-1, 1]
            dec = np.maximum(raw.astype(np.float64) / denom, -1.0)
        else:  # unsigned: [0, 1]
            dec = raw.astype(np.float64) / denom
        dec32 = dec.astype("<f4")
        # Append decoded data (4-byte aligned) to the blob.
        while len(blob) % 4:
            blob.append(0)
        off = len(blob)
        blob.extend(dec32.tobytes())
        new_bvs.append({
            "bufferView": len(g.bufferViews) + len(new_bvs),
            "byteOffset": off,
            "byteLength": len(dec32.tobytes()),
        })
        acc.bufferView = len(g.bufferViews) + len(new_bvs) - 1
        acc.byteOffset = 0
        acc.componentType = 5126
        acc.normalized = False
        acc.min = dec.min(axis=0).tolist()
        acc.max = dec.max(axis=0).tolist()
        n_decoded += 1
    for nb in new_bvs:
        from pygltflib import BufferView
        bv = BufferView()
        bv.buffer = 0
        bv.byteOffset = nb["byteOffset"]
        bv.byteLength = nb["byteLength"]
        g.bufferViews.append(bv)
    for key in ("extensionsUsed", "extensionsRequired"):
        vals = getattr(g, key)
        if vals and "KHR_mesh_quantization" in vals:
            setattr(g, key, [v for v in vals if v != "KHR_mesh_quantization"])
    if g.extensions and "KHR_mesh_quantization" in g.extensions:
        del g.extensions["KHR_mesh_quantization"]
    g.set_binary_blob(bytes(blob))
    g.buffers[0].byteLength = len(blob)
    g.save(out_path)
    print(f"{in_path} -> {out_path}: dequantized {n_decoded} accessors")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
