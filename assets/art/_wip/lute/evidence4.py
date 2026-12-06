#!/usr/bin/env python3
"""Round 4 build and evidence for lute_player (Old Tobin): writes the strips
and sprite.json from tobin4.py into the sprite folder (removing the old,
misnamed pause strip02 and its import file), then the 4x preview, 3x tavern
strips, contact sheet, GIFs, 1x scene with the Newcomer, 4x scale crop and
the palette, strip and frame checks. Run from anywhere."""
import json
import os
import shutil
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import scene  # noqa: E402
import tobin4 as B  # noqa: E402
import orphans4  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
SPR = os.path.join(ROOT, "assets/art/sprites/lute_player")
EV = os.path.join(ROOT, "production/qa/evidence/art/lute_player")
os.makedirs(EV, exist_ok=True)
X, FLOOR = 300, 304          # anchor position in the 640 x 360 scene
CROP = (262, 252, 352, 310)  # 90 x 58 window around him, hearth side to the right
N3 = (0x2E, 0x25, 0x36, 255)
OLD = "patron_lute-player_pause_strip02.png"

# the pause strip holds 4 frames: drop the strip02 name everywhere
for d in (SPR, EV):
    for f in (OLD, OLD + ".import"):
        p = os.path.join(d, f)
        if os.path.exists(p):
            os.remove(p)

# strips and sidecar
st = B.strips()
for name, (s, _) in st.items():
    s.save(os.path.join(SPR, B.FILES[name]))
json.dump(B.sprite_json(), open(os.path.join(SPR, "sprite.json"), "w"), indent=2)
for f in os.listdir(SPR):
    if f.endswith(".png") or f == "sprite.json":
        shutil.copy(os.path.join(SPR, f), os.path.join(EV, f))

bg = scene.base()


def on_bg(cell, z=4):
    c = bg.copy()
    c.alpha_composite(cell, (X - B.ANCHOR[0], FLOOR - B.ANCHOR[1] - 1))
    return c.crop(CROP).resize(((CROP[2] - CROP[0]) * z, (CROP[3] - CROP[1]) * z), Image.NEAREST)


def on_n3(cell, z=4):
    c = Image.new("RGBA", cell.size, N3)
    c.alpha_composite(cell)
    return c.resize((cell.width * z, cell.height * z), Image.NEAREST)


def contact(z=6, crop=(30, 38, 70, 80)):
    cw, ch = crop[2] - crop[0], crop[3] - crop[1]
    n = max(len(c) for _, c in st.values())
    W, H = n * (cw * z + 8) + 8, len(st) * (ch * z + 8) + 8
    out = Image.new("RGBA", (W, H), (0x1C, 0x16, 0x22, 255))
    for r, (name, (_, cells)) in enumerate(st.items()):
        for i, c in enumerate(cells):
            b = Image.new("RGBA", (cw, ch), N3)
            b.alpha_composite(c.crop(crop))
            out.paste(b.resize((cw * z, ch * z), Image.NEAREST), (8 + i * (cw * z + 8), 8 + r * (ch * z + 8)))
    return out


on_bg(st["idle_play"][1][0]).save(os.path.join(EV, "preview_4x.png"))
on_n3(st["idle_play"][1][0]).save(os.path.join(EV, "preview_4x_n3.png"))
for name, (_, cells) in st.items():
    row = [on_bg(c, 3) for c in cells]
    w, h = row[0].size
    out = Image.new("RGBA", (w * len(row) + 4 * (len(row) - 1), h), (0x1C, 0x16, 0x22, 255))
    for i, r in enumerate(row):
        out.paste(r, (i * (w + 4), 0))
    out.save(os.path.join(EV, f"{name}_on_tavern_3x.png"))
    frames = [on_bg(c).convert("P", palette=Image.ADAPTIVE, colors=255) for c in cells]
    frames[0].save(os.path.join(EV, f"{name}_4x.gif"), save_all=True, append_images=frames[1:],
                   duration=B.ANIMS[name]["frame_ms"], loop=0, disposal=1)
contact().save(os.path.join(EV, "contact_all.png"))

# 1x scene with the Newcomer for scale, and its 4x crop
c = bg.copy()
hero, ha = scene.newcomer()
c.alpha_composite(hero, (250 - ha[0], FLOOR - ha[1] - 1))
c.alpha_composite(st["idle_play"][1][0], (X - B.ANCHOR[0], FLOOR - B.ANCHOR[1] - 1))
c.save(os.path.join(EV, "scene_1x.png"))
c.crop((200, 230, 360, 310)).resize((640, 320), Image.NEAREST).save(os.path.join(EV, "scene_scale_4x.png"))

# checks
tools = os.path.join(ROOT, "tools/asset-pipeline")
rep = ["# lute_player: automated checks (observations)", "",
       "Round 4 (`assets/art/_wip/lute/tobin4.py`, evidence by `evidence4.py`). Commands:",
       "`pixelize.py check` per strip and `strip_check.py` on assets/art/sprites/lute_player, both with the",
       "Hearthlight (H) ramp allowed; a colour census over all strips; and `assets/art/_wip/lute/orphans4.py` (per frame: single-pixel",
       "same-colour clusters before and after the build's clean-up pass, interior Ink pixels, bounds and",
       "sound-hole pixels). Observations only.", "", "```"]
for f in sorted(os.listdir(SPR)):
    if f.endswith(".png"):
        r = subprocess.run([sys.executable, os.path.join(tools, "pixelize.py"), "check", os.path.join(SPR, f), "--ramp", "H"],
                           capture_output=True, text=True)
        rep.append(f"{f}: {r.stdout.strip()}")
rep.append("")
r = subprocess.run([sys.executable, os.path.join(tools, "strip_check.py"), SPR, "--ramp", "H"], capture_output=True, text=True)
rep.append(r.stdout.replace(ROOT + "/", "").strip())
rep.append("```")
rep += ["", "## Colour census (all strips)", "", "```"]
names = {v.upper(): k for k, v in {
    "N1": "0E0A12", "N2": "1C1622", "N3": "2E2536", "N4": "463B4F", "N5": "6A5E6E", "N6": "988C94",
    "N7": "CBBFB8", "N8": "F4EDE1", "W1": "3A1F1A", "W2": "5C3324", "W3": "85502F", "W4": "B07444",
    "W5": "D9A066", "W6": "F2CF8C", "F1": "4A1420", "F2": "7A1F2B", "F3": "B3322F", "F4": "E0602F",
    "F5": "F7A13B", "F6": "FFE27A", "L1": "25381F", "L2": "4F6B2E", "L3": "94B04A", "H1": "2A140F",
    "H2": "5E2A12", "H3": "A84A18", "H4": "E07B23", "H5": "FFB54D", "H6": "FFE8B0"}.items()}
count = {}
alphas = set()
for f in sorted(os.listdir(SPR)):
    if f.endswith(".png"):
        im = Image.open(os.path.join(SPR, f)).convert("RGBA")
        for r_, g_, b_, a_ in (im.get_flattened_data() if hasattr(im, "get_flattened_data") else im.getdata()):
            alphas.add(a_)
            if a_:
                h = f"{r_:02X}{g_:02X}{b_:02X}"
                count[h] = count.get(h, 0) + 1
for h, n in sorted(count.items(), key=lambda kv: -kv[1]):
    rep.append(f"{names.get(h, 'OFF-PALETTE'):4} #{h}  {n}")
rep.append(f"colours used: {len(count)}")
rep.append(f"alpha values present: {sorted(alphas)}")
for bad in ("F5", "F6", "W6", "L3"):
    rep.append(f"{bad} pixels: {sum(n for h, n in count.items() if names.get(h) == bad)}")
rep.append("(L3 is used on purpose in round 4: the coat's light tone under the H5 rim and along the sleeve top.)")
rep.append("```")
rep += ["", "## Per frame (cell coordinates; interior Ink = N1 with no transparent 8-neighbour, outside the cell counts as transparent)", "",
        "Single-pixel clusters are counted before and after the build's clean-up pass; the shipped",
        "strips are the 'after' state, which `strip_check.py` measures independently above.", "", "```"]
for name, a in B.ANIMS.items():
    for i, f in enumerate(a["frames"]):
        r = orphans4.frame_report(f)
        bx0, by0, bx1, by1 = r["bbox"]
        rep.append(f"{name} {i}: x {bx0}..{bx1} (width {bx1 - bx0 + 1})  y {by0}..{by1} (height {by1 - by0 + 1})"
                   f"  sound hole px {r['sound_hole_px']}  single-px before {len(r['orphans_before'])}"
                   f" after {len(r['orphans_after'])}  interior Ink {len(r['interior_ink'])}: "
                   + " ".join(f"({x},{y})" for x, y in r["interior_ink"]))
rep.append("```")
open(os.path.join(EV, "palette_check.md"), "w").write("\n".join(rep) + "\n")
print("evidence written to", EV)
