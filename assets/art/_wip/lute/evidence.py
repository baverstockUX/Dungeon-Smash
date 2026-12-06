#!/usr/bin/env python3
"""Evidence for lute_player: raw, strips, 4x previews on the tavern near
background (and on Umbra N3), contact sheet, GIFs, 1x scene with the
Newcomer, palette and strip checks. Run from anywhere."""
import os, shutil, subprocess, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build as B, contact, scene

ROOT = os.path.abspath(os.path.join(HERE, "../../../.."))
SPR = os.path.join(ROOT, "assets/art/sprites/lute_player")
EV = os.path.join(ROOT, "production/qa/evidence/art/lute_player")
os.makedirs(EV, exist_ok=True)
X, FLOOR = 300, 304          # anchor position in the 640 x 360 scene
CROP = (262, 252, 352, 310)  # 90 x 58 window around him, hearth side to the right
N3 = (0x2E, 0x25, 0x36, 255)

shutil.copy(os.path.join(HERE, "raw/L2_tNe48_sheet3.jpg"), os.path.join(EV, "raw.jpg"))
shutil.copy(os.path.join(HERE, "raw/L1_2LuzG_sheet3_whitebg.jpg"), os.path.join(EV, "raw_alt_unused.jpg"))
for f in os.listdir(SPR):
    if f.endswith(".png") or f == "sprite.json":
        shutil.copy(os.path.join(SPR, f), os.path.join(EV, f))

st = B.strips()
bg = scene.base()


def on_bg(cell, z=4):
    c = bg.copy()
    c.alpha_composite(cell, (X - B.ANCHOR[0], FLOOR - B.ANCHOR[1] - 1))
    return c.crop(CROP).resize(((CROP[2] - CROP[0]) * z, (CROP[3] - CROP[1]) * z), Image.NEAREST)


def on_n3(cell, z=4):
    c = Image.new("RGBA", cell.size, N3)
    c.alpha_composite(cell)
    return c.resize((cell.width * z, cell.height * z), Image.NEAREST)


# 4x previews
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
contact.sheet().save(os.path.join(EV, "contact_all.png"))

# 1x scene with the Newcomer for scale, and its 2x
c = bg.copy()
hero, ha = scene.newcomer()
c.alpha_composite(hero, (250 - ha[0], FLOOR - ha[1] - 1))
c.alpha_composite(st["idle_play"][1][0], (X - B.ANCHOR[0], FLOOR - B.ANCHOR[1] - 1))
c.save(os.path.join(EV, "scene_1x.png"))
c.crop((180, 200, 420, 320)).resize((960, 480), Image.NEAREST).save(os.path.join(EV, "scene_scale_4x.png"))

# checks
tools = os.path.join(ROOT, "tools/asset-pipeline")
rep = ["# lute_player: automated checks (observations)", "",
       "Commands: `pixelize.py check FILE --ramp H` per strip and `strip_check.py assets/art/sprites/lute_player --ramp H`.", "", "```"]
for f in sorted(os.listdir(SPR)):
    if f.endswith(".png"):
        r = subprocess.run([sys.executable, os.path.join(tools, "pixelize.py"), "check", os.path.join(SPR, f), "--ramp", "H"],
                           capture_output=True, text=True)
        rep.append(f"{f}: {r.stdout.strip()}")
rep.append("")
r = subprocess.run([sys.executable, os.path.join(tools, "strip_check.py"), SPR, "--ramp", "H"], capture_output=True, text=True)
rep.append(r.stdout.replace(ROOT + "/", "").strip())
rep.append("```")
open(os.path.join(EV, "palette_check.md"), "w").write("\n".join(rep) + "\n")
print("evidence written to", EV)
