#!/usr/bin/env python3
"""Build sedan color variants from the reference car GLB.

Recolors ONLY the red body-paint pixels of the baked texture (hue shift),
leaving windows / tires / chrome untouched, then rebuilds the GLB with the
new texture appended to the BIN chunk (other bufferViews untouched).
Usage: python3 make_sedan_variants.py
Outputs: models/sedan-red.glb (original), sedan-blue.glb, sedan-purple.glb
"""
import json, struct, os
import numpy as np
from PIL import Image

SRC = "/home/hatch/workspace/zcorpse/models/new-car/car-new.glb"
TEX = "/tmp/new-car-texture-0.png"
OUTDIR = "/home/hatch/workspace/zcorpse/models"

def recolor(src_png, target_hue_deg, out_png):
    im = Image.open(src_png).convert("RGB")
    arr = np.asarray(im).astype(np.int16)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    # red-dominant paint pixels only: windows (gray), tires (dark), chrome
    # (near-gray) all fail this mask.
    mask = (r > 90) & ((r - g) > 35) & ((r - b) > 35)
    print(f"{out_png}: paint pixels {int(mask.sum())} / {mask.size}")
    hsv = np.asarray(im.convert("HSV")).astype(np.int16)
    # PIL HSV: H 0-255 maps 0-360deg
    hsv[..., 0][mask] = int(round(target_hue_deg / 360.0 * 255))
    out = Image.fromarray(np.asarray(hsv, dtype=np.uint8), "HSV").convert("RGB")
    out.save(out_png)
    print(f"  wrote {out_png} {os.path.getsize(out_png)} bytes")

def rebuild_glb(new_tex_path, out_path):
    data = open(SRC, "rb").read()
    clen, ctype = struct.unpack("<II", data[12:20])
    js = json.loads(data[20:20 + clen])
    bin_off = 20 + clen
    blen, btype = struct.unpack("<II", data[bin_off:bin_off + 8])
    old_bin = data[bin_off + 8: bin_off + 8 + blen]
    img_bv = js["images"][0]["bufferView"]
    new_tex = open(new_tex_path, "rb").read()
    # Clean rebuild: re-lay the BIN view by view, swapping in the new
    # texture for the image view, so no dead bytes remain. Offsets of the
    # views after the image shift; accessors only name views, so updating
    # the views is enough.
    parts = []
    off = 0
    for i, bv in enumerate(js["bufferViews"]):
        seg = new_tex if i == img_bv else old_bin[bv.get("byteOffset", 0): bv.get("byteOffset", 0) + bv["byteLength"]]
        seg += b"\x00" * ((-len(seg)) % 4)
        bv["byteOffset"] = off
        bv["byteLength"] = len(new_tex) if i == img_bv else bv["byteLength"]
        parts.append(seg)
        off += len(seg)
    new_bin = b"".join(parts)
    js["buffers"][0]["byteLength"] = len(new_bin)
    jbytes = json.dumps(js, separators=(",", ":")).encode()
    jbytes += b" " * ((-len(jbytes)) % 4)
    total = 12 + 8 + len(jbytes) + 8 + len(new_bin)
    out = struct.pack("<III", 0x46546C67, 2, total)
    out += struct.pack("<II", len(jbytes), 0x4E4F534A) + jbytes
    out += struct.pack("<II", len(new_bin), 0x004E4942) + new_bin
    open(out_path, "wb").write(out)
    print(f"  wrote {out_path} {len(out)} bytes (new tex {len(new_tex)} bytes)")

def verify(path):
    data = open(path, "rb").read()
    clen, _ = struct.unpack("<II", data[12:20])
    js = json.loads(data[20:20 + clen])
    tris = sum(js["accessors"][p["indices"]]["count"] // 3
               for m in js["meshes"] for p in m["primitives"])
    print(f"  verify {os.path.basename(path)}: meshes={len(js['meshes'])} tris={tris} "
          f"images={len(js.get('images', []))} nodes={[n.get('name') for n in js['nodes']]}")

if __name__ == "__main__":
    # red = the original file, byte-identical copy
    import shutil
    shutil.copy(SRC, f"{OUTDIR}/sedan-red.glb")
    print("red: copied original")
    verify(f"{OUTDIR}/sedan-red.glb")
    recolor(TEX, 215, "/tmp/sedan-texture-blue.png")
    rebuild_glb("/tmp/sedan-texture-blue.png", f"{OUTDIR}/sedan-blue.glb")
    verify(f"{OUTDIR}/sedan-blue.glb")
    recolor(TEX, 275, "/tmp/sedan-texture-purple.png")
    rebuild_glb("/tmp/sedan-texture-purple.png", f"{OUTDIR}/sedan-purple.glb")
    verify(f"{OUTDIR}/sedan-purple.glb")
