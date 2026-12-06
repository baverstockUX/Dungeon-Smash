#!/usr/bin/env python3
"""Round 2 character evidence: automated checks, lineup, Act 1 composite,
per-entity contact sheets. Observations only (no verdicts).

python3 evidence_r2.py   (run from anywhere)
"""
import glob
import json
import os
import shutil
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))
sys.path.insert(0, os.path.join(REPO, "tools/asset-pipeline"))
import pixelize  # noqa: E402

EV = os.path.join(REPO, "production/qa/evidence/art")
BG = (0x2E, 0x25, 0x36, 255)
ORDER = ["newcomer", "rat_swarm", "cellar_grunt", "cellar_archer", "mould_caster", "barrel_brute", "cellar_warden"]
PAL = set(pixelize.palette("M"))


def check():
    lines = ["# Round 2 character checks (A1): observations, not verdicts", "",
             "Allowed colours: master 32 plus the M (Cellar Mould) ramp. Every strip is",
             "checked for off-palette opaque pixels, alpha other than 0 or 255, canvas",
             "size against cell x frames, and lone pixels (no 4-neighbour of the same colour).", "",
             "| entity | anim | file | size | frames | frame_ms | off-palette | semi-alpha | lone px |",
             "|---|---|---|---|---|---|---|---|---|"]
    tot_off = tot_semi = 0
    for e in ORDER:
        s = json.load(open(f"{REPO}/assets/art/sprites/{e}/sprite.json"))
        cw, ch = s["cell"]
        for k, a in s["anims"].items():
            im = Image.open(f"{REPO}/assets/art/sprites/{e}/{a['file']}").convert("RGBA")
            px = im.load()
            off = semi = lone = 0
            for y in range(im.height):
                for x in range(im.width):
                    p = px[x, y]
                    if p[3] not in (0, 255):
                        semi += 1
                    if p[3] and p[:3] not in PAL:
                        off += 1
                    if p[3] and not any(0 <= x + dx < im.width and 0 <= y + dy < im.height and px[x + dx, y + dy] == p
                                        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                        lone += 1
            size_ok = "" if im.size == (cw * a["frames"], ch) else " (MISMATCH)"
            tot_off += off
            tot_semi += semi
            lines.append(f"| {e} | {k} | {a['file']} | {im.width}x{im.height}{size_ok} | {a['frames']} | "
                         f"{','.join(map(str, a['frame_ms']))} | {off} | {semi} | {lone} |")
    lines += ["", f"Totals: off-palette {tot_off}, semi-alpha {tot_semi}."]
    open(f"{EV}/check_characters_round2.md", "w").write("\n".join(lines) + "\n")
    print(f"off-palette {tot_off}, semi-alpha {tot_semi}")


def idle_fig(e):
    s = json.load(open(f"{REPO}/assets/art/sprites/{e}/sprite.json"))
    cw, ch = s["cell"]
    im = Image.open(f"{REPO}/assets/art/sprites/{e}/" + s["anims"]["idle"]["file"]).convert("RGBA").crop((0, 0, cw, ch))
    return im.crop(im.getbbox())


def lineup():
    figs = [idle_fig(e) for e in ORDER]
    W = sum(f.width for f in figs) + 12 * (len(figs) + 1)
    H = max(f.height for f in figs) + 40
    can = Image.new("RGBA", (W, H), BG)
    x, base = 12, H - 16
    for f in figs:
        can.alpha_composite(f, (x, base - f.height))
        x += f.width + 12
    for yy in range(base, H):
        for xx in range(W):
            can.putpixel((xx, yy), (0x46, 0x3B, 0x4F, 255) if yy == base or xx % 16 == 0 else (0x1C, 0x16, 0x22, 255))
    can.save(f"{EV}/lineup_act1_1x.png")
    can.resize((W * 4, H * 4), Image.NEAREST).save(f"{EV}/lineup_act1_4x.png")
    # 1x over the Act 1 far and mid layers (640x360), standing on y = 320
    far = Image.open(f"{REPO}/assets/art/backgrounds/act1/far.png").convert("RGBA")
    mid = Image.open(f"{REPO}/assets/art/backgrounds/act1/mid.png").convert("RGBA")
    sc = far.copy()
    sc.alpha_composite(mid)
    x = 24
    for f in figs:
        sc.alpha_composite(f, (x, 320 - f.height))
        x += f.width + 14
    sc.save(f"{EV}/lineup_act1_on_bg_1x.png")
    sc.resize((sc.width * 3, sc.height * 3), Image.NEAREST).save(f"{EV}/lineup_act1_on_bg_3x.png")


def contact_all():
    """Per entity: every animation as a row, cells on Umbra, 3x."""
    for e in ORDER:
        s = json.load(open(f"{REPO}/assets/art/sprites/{e}/sprite.json"))
        cw, ch = s["cell"]
        rows = [Image.open(f"{REPO}/assets/art/sprites/{e}/{a['file']}").convert("RGBA") for a in s["anims"].values()]
        W = max(r.width + 2 * (r.width // cw) for r in rows)
        can = Image.new("RGBA", (W, (ch + 2) * len(rows)), (0x1C, 0x16, 0x22, 255))
        for j, r in enumerate(rows):
            for i in range(r.width // cw):
                b = Image.new("RGBA", (cw, ch), BG)
                b.alpha_composite(r.crop((i * cw, 0, (i + 1) * cw, ch)))
                can.paste(b, (i * (cw + 2), j * (ch + 2)))
        d = f"{EV}/{e}"
        os.makedirs(d, exist_ok=True)
        k = 3 if cw < 300 else 2
        can.resize((can.width * k, can.height * k), Image.NEAREST).save(f"{d}/contact_all.png")
        raw = {"newcomer": "newcomer_idle_v3.jpg"}.get(e, f"{e}_a.jpg")
        shutil.copy(f"{HERE}/raw/{raw}", f"{d}/model_sheet_raw.jpg")


if __name__ == "__main__":
    check()
    lineup()
    contact_all()
