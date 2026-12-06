#!/usr/bin/env python3
"""Round 3 portraits: one matched lineup, processed identically (96 x 96).

Source: one six-up lineup prompt run twice on flow sMiRN36RoKFbnS09qoAh
(A = hIRPvQ1VQOfuXNHiot2I, B = LxaL3d6YPAv8OeWlBI4n). Same artist hand, same
top light, all facing right. Per character the only differences are the pick
(A or B) and the measured eye line and eye-to-chin distance used to scale, so
every head lands at the same size (eye-to-chin about 15 px) with the eyes on
rows 38 to 40. Then the identical chain for all six:
scenepix (area downscale, quantise to master plus Hearthlight) -> cleanpix
(posterise each material to 4 tones of its own ramp, merge clusters under
2 px, remove isolated pixels) -> H5 rim on top-facing edges -> 1 px Ink outline
(bottom open).
"""
import os
import sys

import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import cleanpix as cp  # noqa: E402
import scenepix as sp  # noqa: E402

W = os.path.dirname(os.path.abspath(__file__))
SHEETS = {"A": "raw/portraits_A_hIRP.jpg", "B": "raw/portraits_B_LxaL.jpg"}
CELL_W, CELL_H = 256, 216
EYE_ROW = 38
E2C = 15.0  # target eye-to-chin in output px (head about 36 px tall)
# id: (sheet, row, col, eye_y, eye_to_chin, x0 override or None, eye row)
CAST = {
    "mara": ("B", 0, 0, 65, 33, None, 38),
    "tobin": ("B", 0, 1, 77, 33.3, None, 40),
    "brenna": ("A", 0, 2, 69, 35, None, 38),
    "ysolde": ("A", 1, 0, 66, 29, None, 38),
    "pip": ("A", 1, 1, 80, 33.3, 34, 40),
    "hal": ("A", 1, 2, 76, 31, 46, 38),
}
# Face boxes (output px, x0, x1): eyes, brows and mouths are protected from
# the cluster filters so 1 px features survive; everything else is cleaned.
FACE_X = {"mara": (44, 74), "tobin": (48, 78), "brenna": (38, 68), "ysolde": (48, 76),
          "pip": (30, 54), "hal": (38, 64)}
MAGENTA = np.array([255, 0, 255], np.uint8)
ALLOW = [h for h in ("0E0A12 1C1622 2E2536 463B4F 6A5E6E 988C94 CBBFB8 F4EDE1 3A1F1A 5C3324 85502F "
                     "B07444 D9A066 F2CF8C 4A1420 7A1F2B E0602F F7A13B FFE27A 142033 1F3550 2F5470 "
                     "4C7F94 7FB3B8 C2E3DC 25381F 4F6B2E 94B04A 3D2459 6B3F8C A574C9 "
                     "2A140F 5E2A12 A84A18 FFB54D FFE8B0").split()]


def keymask(a):
    ri = a.astype(np.int32)
    return ((ri[..., 0] + ri[..., 2]) / 2 - ri[..., 1] > 90) & (np.abs(ri[..., 0] - ri[..., 2]) < 80)


def cell(name):
    sheet, row, col, eye, e2c, x0o, eye_row = CAST[name]
    im = np.array(Image.open(os.path.join(W, SHEETS[sheet])).convert("RGB"))
    c = im[row * CELL_H:(row + 1) * CELL_H, col * CELL_W:(col + 1) * CELL_W].copy()
    k = keymask(c)
    # bust bottom: last row that is mostly figure; extend that row downwards
    # so the cut edge reaches the frame bottom on every portrait.
    fill = (~k).mean(1)
    rows = np.nonzero(fill > 0.3)[0]
    bb = int(rows.max())
    bb -= 2
    c[bb + 1:] = MAGENTA
    pad = np.repeat(c[bb:bb + 1], 60, 0)
    c = np.concatenate([c[:bb + 1], pad, np.tile(MAGENTA, (40, CELL_W, 1))], 0)
    k = keymask(c)
    cols = np.nonzero((~k[:bb]).any(0))[0]
    s = E2C / e2c
    size = 96 / s
    if x0o is None:
        x0 = (cols.min() + cols.max()) / 2 - size / 2
    else:
        x0 = x0o
    y0 = eye - eye_row / s
    # place onto a magenta canvas
    S = int(round(size))
    out = np.tile(MAGENTA, (S, S, 1))
    xi, yi = int(round(x0)), int(round(y0))
    for yy in range(S):
        sy = yi + yy
        if 0 <= sy < c.shape[0]:
            xs0, xs1 = max(0, xi), min(c.shape[1], xi + S)
            out[yy, xs0 - xi:xs1 - xi] = c[sy, xs0:xs1]
    return Image.fromarray(out), {"scale": round(s, 3), "crop": S, "x0": xi, "y0": yi, "bust_bottom": bb}


def build(name):
    src, geo = cell(name)
    img, info = sp.process(src, 96, 96, "portrait", "H", key=True, min_size=2, median=3, allow=ALLOW,
                           outline=False, grow=1, chroma_w=0.7, lights_on=(name == "hal"))
    a = np.array(img)
    groups = ["N", "W", "F", "C", "L", "A", "H"]
    if name == "ysolde":
        # bible 5.3: her hood lining is exactly Velvet V3 and V4
        for s_hex, d_hex in (("7A1F2B", "8E2C6E"), ("4A1420", "631C55")):
            m = (a[..., :3] == np.array(sp.rgb(s_hex))).all(-1) & (a[..., 3] > 0)
            a[m, :3] = sp.rgb(d_hex)
        groups.append("V")
    if name == "brenna":
        # copper crop: Blood and Wine read pink on her hair; Hearthlight H3/H2 are copper
        for s_hex, d_hex in (("7A1F2B", "A84A18"), ("4A1420", "5E2A12")):
            sub = a[:44]
            m = (sub[..., :3] == np.array(sp.rgb(s_hex))).all(-1) & (sub[..., 3] > 0)
            sub[m, :3] = sp.rgb(d_hex)
    img = Image.fromarray(a, "RGBA")
    if os.environ.get("NOCLEAN"):
        cinfo = {}
    else:
      face = np.zeros((96, 96), bool)
      fx0, fx1 = FACE_X[name]
      face[26:56, fx0:fx1] = True
      img, cinfo = cp.clean(img, groups=groups, min_cluster=3, min_region=6, mat_passes=1, mat_size=3,
                            label_passes=0, mode_size=3, max_same=0, passes=1, posterise_on=False,
                            protect=face)
    if name == "ysolde":
        b = np.array(img)
        for s_hex, d_hex in (("1A0B1E", "631C55"), ("3A1238", "631C55"), ("C04F8A", "8E2C6E"), ("F08CB4", "8E2C6E")):
            m = (b[..., :3] == np.array(sp.rgb(s_hex))).all(-1) & (b[..., 3] > 0)
            b[m, :3] = sp.rgb(d_hex)
        img = Image.fromarray(b, "RGBA")
    img = cp.rim_and_outline(img, rim_hex="FFB54D", rim_rows=slice(0, 70))
    info.update(geo)
    info.update(cinfo)
    return img, info


if __name__ == "__main__":
    os.makedirs(os.path.join(W, "out"), exist_ok=True)
    for n in CAST:
        img, info = build(n)
        img.save(os.path.join(W, "out", f"portrait_{n}.png"))
        print(n, info)
