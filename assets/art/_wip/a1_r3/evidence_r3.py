#!/usr/bin/env python3
"""Round 3 character evidence: palette/alpha/canvas checks, standing heights
and onion-skin volume observations, line-ups (plain and on the Act 1
layers), per-entity contact sheets. Observations only, no verdicts.

python3 evidence_r3.py
"""
import json
import os
import shutil
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "../a1_r2"))
import evidence_r2 as e2  # noqa: E402

REPO, EV, BG, ORDER, PAL = e2.REPO, e2.EV, e2.BG, e2.ORDER, e2.PAL
INK = (0x0E, 0x0A, 0x12)


def frames(e, anim):
    s = json.load(open(f"{REPO}/assets/art/sprites/{e}/sprite.json"))
    cw, ch = s["cell"]
    a = s["anims"][anim]
    im = np.array(Image.open(f"{REPO}/assets/art/sprites/{e}/{a['file']}").convert("RGBA"))
    return [im[:, i * cw:(i + 1) * cw] for i in range(a["frames"])]


def heights(fr):
    out = []
    for f in fr:
        ys = np.where((f[..., 3] > 0).any(axis=1))[0]
        out.append(int(ys[-1] - ys[0] + 1) if len(ys) else 0)
    return out


def onion(fr):
    """Head: top row of the figure. Torso: centroid of the opaque pixels in
    the band 25 to 60 % of the idle height below the head (arms, weapons and
    feet mostly excluded). Reports the max spread across frames, in px."""
    tops, cxs, cys = [], [], []
    for f in fr:
        op = f[..., 3] > 0
        ys = np.where(op.any(axis=1))[0]
        if not len(ys):
            continue
        top, bot = ys[0], ys[-1]
        h = bot - top + 1
        band = op.copy()
        band[: top + int(0.25 * h)] = False
        band[top + int(0.6 * h):] = False
        yy, xx = np.where(band)
        tops.append(top)
        cxs.append(xx.mean())
        cys.append(yy.mean())
    sp = lambda v: max(v) - min(v) if v else 0  # noqa: E731
    return sp(tops), sp(cxs), sp(cys)


def check():
    L = ["# Round 3 character checks (A1): observations, not verdicts", "",
         "Allowed colours: master 32 plus the M (Cellar Mould) ramp. Each strip: off-palette",
         "opaque pixels, alpha other than 0 or 255, canvas against cell x frames, lone pixels",
         "(no 4-neighbour of the same colour; single-pixel Ink steps, 1 px rims and 2 px eyes",
         "count here, so this column overstates noise), figure height per frame.", "",
         "| entity | anim | file | size | frames | frame_ms | off-palette | semi-alpha | lone px | heights (px) |",
         "|---|---|---|---|---|---|---|---|---|---|"]
    tot_off = tot_semi = 0
    for e in ORDER:
        s = json.load(open(f"{REPO}/assets/art/sprites/{e}/sprite.json"))
        cw, ch = s["cell"]
        for k, a in s["anims"].items():
            im = np.array(Image.open(f"{REPO}/assets/art/sprites/{e}/{a['file']}").convert("RGBA"))
            al = im[..., 3]
            semi = int(((al > 0) & (al < 255)).sum())
            op = al > 0
            cols = [tuple(c) for c in im[..., :3][op]]
            off = sum(1 for c in cols if c not in PAL)
            lone = 0
            H, W = al.shape
            for y, x in zip(*np.where(op)):
                p = tuple(im[y, x])
                if not any(0 <= x + dx < W and 0 <= y + dy < H and tuple(im[y + dy, x + dx]) == p
                           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                    lone += 1
            size_ok = "" if (W, H) == (cw * a["frames"], ch) else " (MISMATCH)"
            tot_off += off
            tot_semi += semi
            L.append(f"| {e} | {k} | {a['file']} | {W}x{H}{size_ok} | {a['frames']} | "
                     f"{','.join(map(str, a['frame_ms']))} | {off} | {semi} | {lone} | "
                     f"{','.join(map(str, heights(frames(e, k))))} |")
    L += ["", f"Totals: off-palette {tot_off}, semi-alpha {tot_semi}.", "",
          "## Volume lock (onion skin)", "",
          "Spread across the frames of each looping animation: head = top row of the figure;",
          "torso x / y = centroid of the band 25 to 60 % down the figure. The brief's target is",
          "1 px for head and torso. Walk cycles bob by design, so their head spread is shown",
          "for information.", "",
          "| entity | anim | head spread | torso x spread | torso y spread |", "|---|---|---|---|---|"]
    for e in ORDER:
        for k in ("idle", "move", "run"):
            try:
                fr = frames(e, k)
            except KeyError:
                continue
            a, b, c = onion(fr)
            L.append(f"| {e} | {k} | {a} | {b:.1f} | {c:.1f} |")
    # rim share per entity idle
    L += ["", "## Rim colour share (idle frame 0, % of opaque pixels)", "",
          "| entity | rim colour | share |", "|---|---|---|"]
    rims = {"newcomer": (0xF2, 0xCF, 0x8C), "barrel_brute": (0xF7, 0xA1, 0x3B), "cellar_warden": (0xDC, 0xD9, 0x8E)}
    for e in ORDER:
        f = frames(e, "idle")[0]
        op = f[..., 3] > 0
        rc = rims.get(e, (0xCB, 0xBF, 0xB8))
        n = int((op & (f[..., 0] == rc[0]) & (f[..., 1] == rc[1]) & (f[..., 2] == rc[2])).sum())
        L.append(f"| {e} | #{'%02X%02X%02X' % rc} | {100 * n / op.sum():.1f} |")
    open(f"{EV}/check_characters_round3.md", "w").write("\n".join(L) + "\n")
    print(f"off-palette {tot_off}, semi-alpha {tot_semi}")


def contact_all():
    e2.contact_all()
    shutil.copy(f"{HERE}/raw/cellar_archer_a.jpg", f"{EV}/cellar_archer/model_sheet_raw.jpg")


if __name__ == "__main__":
    check()
    e2.lineup()
    contact_all()
