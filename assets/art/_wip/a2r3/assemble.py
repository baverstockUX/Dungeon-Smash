#!/usr/bin/env python3
"""Round 3: copy built files to the game paths and write all evidence.

Per asset in production/qa/evidence/art/<asset_id>/: raw.jpg (the generation
the asset comes from; for 1:1 drawn assets, the composition source), the
processed file, preview_4x.png on Umbra N3; seam checks for wrapping layers;
640 x 360 mock-ups with the Newcomer (and a Cellar Grunt in Act 1); tiling
mock-ups that build terrain from the 47-tile blob set by mask; the portrait
cast sheet and a dialogue-panel mock. palette_check_round3.md holds the
automated observations for every shipped file.
Run from the repo root: python3 assets/art/_wip/a2r3/assemble.py
"""
import json
import os
import random
import shutil
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "asset-pipeline"))
import pixelize as px  # noqa: E402
import scenepix as sp  # noqa: E402

OUT = os.path.join(HERE, "out")
RAW = os.path.join(HERE, "raw")
EV = os.path.join(ROOT, "production/qa/evidence/art")
ART = os.path.join(ROOT, "assets/art")
N3 = (0x2E, 0x25, 0x36, 255)

ASSETS = {
    "bg_act1_far": ("act1_far.png", "backgrounds/act1/far.png", "act1_far_A_ObAX.jpg", "M", "N4"),
    "bg_act1_mid": ("act1_mid.png", "backgrounds/act1/mid.png", "act1_mid_A_gBVw.jpg", "M", "N4"),
    "tile_act1": ("tiles_act1.png", "tiles/act1/tiles.png", None, "M", None),
    "tile_tavern": ("tiles_tavern.png", "tiles/tavern/tiles.png", None, "H", None),
    "bg_tavern_near": ("tavern_near.png", "backgrounds/tavern/near.png", "tavern_near_B_Ddpa.jpg", "H", "N5"),
    "bg_tavern_far": ("tavern_far.png", "backgrounds/tavern/far.png", None, "H", "N4"),
    "bg_tavern_mid": ("tavern_mid.png", "backgrounds/tavern/mid.png", None, "H", None),
    "bg_title_far": ("title_far.png", "backgrounds/title/far.png", "title_A_DEZ9.jpg", "H", None),
}
CAST = ("mara", "tobin", "brenna", "ysolde", "pip", "hal")
for n in CAST:
    sheet = "portraits_B_LxaL.jpg" if n in ("mara", "tobin") else "portraits_A_hIRP.jpg"
    ASSETS[f"portrait_{n}"] = (f"portrait_{n}.png", f"portraits/{n}.png", sheet, "H", None)
EXTRA = {"portrait_ysolde": ["631C55", "8E2C6E"]}


def preview(img, scale=4):
    bg = Image.new("RGBA", img.size, N3)
    bg.alpha_composite(img.convert("RGBA"))
    return bg.resize((img.width * scale, img.height * scale), Image.NEAREST)


def frame(sprite_dir, anim):
    d = json.load(open(os.path.join(ART, "sprites", sprite_dir, "sprite.json")))
    cw, ch = d["cell"]
    strip = Image.open(os.path.join(ART, "sprites", sprite_dir, d["anims"][anim]["file"])).convert("RGBA")
    return strip.crop((0, 0, cw, ch)), d["anchor"]


def place(canvas, spr, anchor, x, y, flip=False):
    if flip:
        spr = spr.transpose(Image.FLIP_LEFT_RIGHT)
        anchor = (spr.width - 1 - anchor[0], anchor[1])
    canvas.alpha_composite(spr, (x - anchor[0], y - anchor[1] - 1))


def shade(img, k):
    a = np.array(img.convert("RGBA")).astype(float)
    a[..., :3] *= k
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def modulate(img, hexcol):
    c = np.array(sp.rgb(hexcol), float) / 255
    a = np.array(img.convert("RGBA")).astype(float)
    a[..., :3] *= c
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def tile(atlas, c, r):
    return atlas.crop((c * 16, r * 16, c * 16 + 16, r * 16 + 16))


def blob_lookup(table, solid, x, y, rng, row_top=0, row_fill=1):
    """Cell for grid (x, y) of a boolean solid map, via the 47-tile table;
    the full-surround cases use the 8 variants of rows 0 and 1."""
    h, w = solid.shape

    def s(xx, yy):
        if yy < 0 or yy >= h:
            return yy >= h  # below the map counts as solid, above as air
        return bool(solid[yy, xx % w]) if 0 <= xx < w else True
    m = 0
    N, NE, E, SE, S_, SW, W_, NW = 1, 2, 4, 8, 16, 32, 64, 128
    if s(x, y - 1): m |= N
    if s(x + 1, y): m |= E
    if s(x, y + 1): m |= S_
    if s(x - 1, y): m |= W_
    if m & N and m & E and s(x + 1, y - 1): m |= NE
    if m & S_ and m & E and s(x + 1, y + 1): m |= SE
    if m & S_ and m & W_ and s(x - 1, y + 1): m |= SW
    if m & N and m & W_ and s(x - 1, y - 1): m |= NW
    if m == 255:
        return rng.randrange(8), row_fill
    if m == 255 & ~N & ~NE & ~NW:
        return rng.randrange(8), row_top
    return tuple(table[str(m)])


def terrain(atlas, table, solid, rng, canvas, ox=0, oy=0):
    for y in range(solid.shape[0]):
        for x in range(solid.shape[1]):
            if solid[y, x]:
                c, r = blob_lookup(table, solid, x, y, rng)
                canvas.alpha_composite(tile(atlas, c, r), (ox + x * 16, oy + y * 16))


def act1_mockup(table):
    far = Image.open(os.path.join(ART, "backgrounds/act1/far.png")).convert("RGBA")
    mid = Image.open(os.path.join(ART, "backgrounds/act1/mid.png")).convert("RGBA")
    atlas = Image.open(os.path.join(ART, "tiles/act1/tiles.png")).convert("RGBA")
    hero, ha = frame("newcomer", "idle")
    grunt, ga = frame("cellar_grunt", "idle")
    rng = random.Random(4)
    solid = np.zeros((23, 40), bool)
    solid[19:, :] = True                      # floor at y 304
    solid[16:19, 28:31] = True                # a raised block, 3 x 3
    solid[17:19, 31:33] = True                # a step beside it (inner corner)
    solid[0:2, 6:16] = True                   # a ceiling ledge with an underside
    solid[2, 8:12] = True
    fg = Image.new("RGBA", (640, 368), (0, 0, 0, 0))
    terrain(atlas, table, solid, rng, fg)
    fg = fg.crop((0, 0, 640, 360))
    for i, x in enumerate(range(176, 176 + 80, 16)):
        k = 0 if i == 0 else (2 if i == 4 else 1)
        fg.alpha_composite(tile(atlas, k, 2), (x, 232))
    fg.alpha_composite(tile(atlas, 5, 2), (128, 288))   # candle
    fg.alpha_composite(tile(atlas, 7, 2), (96, 288))    # cask
    fg.alpha_composite(tile(atlas, 3, 2), (352, 288))   # spikes
    place(fg, hero, ha, 240, 304)
    place(fg, grunt, ga, 410, 304, flip=True)
    out = {}
    for label, (fk, mk, tint) in {"source": (1.0, 1.0, None), "ingame": (0.6, 0.72, "8a7fa6")}.items():
        c = Image.new("RGBA", (640, 360), (0x0E, 0x0A, 0x12, 255))
        c.alpha_composite(shade(far, fk), (0, -8))
        c.alpha_composite(shade(mid, mk), (0, -8))
        c.alpha_composite(fg)
        if tint:
            c = modulate(c, tint)
        out[label] = c
    return out


def tavern_mockup(props):
    far = Image.open(os.path.join(ART, "backgrounds/tavern/far.png")).convert("RGBA")
    near = Image.open(os.path.join(ART, "backgrounds/tavern/near.png")).convert("RGBA")
    fgl = Image.open(os.path.join(ART, "backgrounds/tavern/mid.png")).convert("RGBA").crop((0, 0, 640, 120))
    atlas = Image.open(os.path.join(ART, "tiles/tavern/tiles.png")).convert("RGBA")
    hero, ha = frame("newcomer", "idle")
    c = Image.new("RGBA", (640, 360), (0, 0, 0, 255))
    c.alpha_composite(far)
    c.alpha_composite(Image.new("RGBA", (640, 98), (0x3A, 0x1F, 0x1A, 255)), (0, 262))
    c.alpha_composite(near)
    rng = random.Random(3)
    for x in range(0, 640, 16):
        c.alpha_composite(tile(atlas, rng.randrange(8), 0), (x, 304))
        for y in range(320, 360, 16):
            c.alpha_composite(tile(atlas, rng.randrange(8), 1), (x, y))

    def prop(name, x):
        px0, py0, w, h = props[name]
        c.alpha_composite(atlas.crop((px0, py0, px0 + w, py0 + h)), (x, 304 - h))
    prop("round_table", 150)
    prop("bar_stool", 200)
    prop("big_cask", 566)
    prop("dog_bowl", 420)
    prop("crates", 20)
    c.alpha_composite(tile(atlas, 5, 2), (270, 288))   # small stool from row 2
    place(c, hero, ha, 330, 304)
    c.alpha_composite(fgl)
    return c


def tiling_mockup(atlas, table, seed, bg):
    """A 24 x 9 cell field of islands, ledges, a pit and a pillar, all edges
    picked from the blob table by neighbour mask."""
    rng = random.Random(seed)
    solid = np.zeros((9, 24), bool)
    solid[6:, :] = True
    solid[6:, 9:12] = False          # a pit
    solid[3:6, 4:7] = True           # a block on the floor
    solid[4:6, 7] = True             # a step (inner corner)
    solid[2, 14:20] = True           # a floating ledge
    solid[1:3, 16:18] = True
    solid[3:6, 21] = True            # a one-wide pillar
    solid[1, 1] = True               # a single block
    mk = Image.new("RGBA", (24 * 16, 9 * 16), bg)
    terrain(atlas, table, solid, rng, mk)
    return mk


def dialogue_mock():
    """Each portrait as the dialogue box would show it: on a Soot panel with
    an Ink frame (UI layer), so cloak edges can be judged against Soot."""
    W_, H_ = 6 * 112 + 8, 112
    c = Image.new("RGBA", (W_, H_), (0x0E, 0x0A, 0x12, 255))
    for i, n in enumerate(CAST):
        x = 8 + i * 112
        panel = Image.new("RGBA", (104, 104), (0x1C, 0x16, 0x22, 255))
        c.alpha_composite(panel, (x - 4, 4))
        c.alpha_composite(Image.open(os.path.join(ART, f"portraits/{n}.png")).convert("RGBA"), (x, 8))
    return c


def main():
    report = ["# Round 3 automated checks (scenepix.report): observations, not verdicts", ""]
    for aid, (built, game, raw, ramp, cap) in ASSETS.items():
        src = os.path.join(OUT, built)
        dst = os.path.join(ART, game)
        img = Image.open(src).convert("RGBA")
        a = np.array(img)
        a[a[..., 3] < 128] = 0
        a[a[..., 3] >= 128, 3] = 255
        Image.fromarray(a, "RGBA").save(dst)
        ed = os.path.join(EV, aid)
        os.makedirs(ed, exist_ok=True)
        for f in os.listdir(ed):
            if f.endswith(".png") or f == "raw.jpg":
                os.remove(os.path.join(ed, f))
        if raw:
            shutil.copy(os.path.join(RAW, raw), os.path.join(ed, "raw.jpg"))
        shutil.copy(dst, os.path.join(ed, os.path.basename(dst)))
        preview(Image.open(dst)).save(os.path.join(ed, "preview_4x.png"))
        rep = sp.report(dst, ramp, cap)
        if aid in EXTRA:
            pal = {tuple(c) for c in px.palette(ramp)} | {sp.rgb(h) for h in EXTRA[aid]}
            op = a[..., 3] == 255
            off = sum(1 for c in map(tuple, a[..., :3][op]) if c not in pal)
            rep += f"\n  with Velvet V3, V4 (bible 5.3, Ysolde only): off-palette {off}"
        report.append(f"## {aid}\n```\n{rep}\n```")
        print(rep)
    for f in ("tiles_blob47.json", "tiles_tavern_blob47.json"):
        shutil.copy(os.path.join(OUT, f), os.path.join(ART, "tiles", "act1" if "act1" in f or f == "tiles_blob47.json" else "tavern", "blob47.json"))
    ta = json.load(open(os.path.join(OUT, "tiles_blob47.json")))["mask_to_cell"]
    tb_all = json.load(open(os.path.join(OUT, "tiles_tavern_blob47.json")))
    tb, props = tb_all["mask_to_cell"], tb_all["props_32"]
    for aid in ("bg_act1_far", "bg_act1_mid", "bg_tavern_far", "bg_tavern_near", "bg_tavern_mid"):
        img = Image.open(os.path.join(ART, ASSETS[aid][1])).convert("RGBA")
        t = Image.new("RGBA", (1280, 360), N3)
        t.alpha_composite(img, (0, 0)); t.alpha_composite(img, (640, 0))
        t.save(os.path.join(EV, aid, "tiled_twice_1x.png"))
        t.crop((640 - 80, 0, 640 + 80, 360)).resize((480, 1080), Image.NEAREST).save(os.path.join(EV, aid, "seam_check_3x.png"))
    m = act1_mockup(ta)
    for k, img in m.items():
        for aid in ("bg_act1_far", "bg_act1_mid", "tile_act1"):
            img.save(os.path.join(EV, aid, f"composite_{k}_1x.png"))
            img.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, aid, f"composite_{k}_2x.png"))
    tv = tavern_mockup(props)
    for aid in ("bg_tavern_near", "bg_tavern_far", "bg_tavern_mid", "tile_tavern"):
        tv.save(os.path.join(EV, aid, "composite_1x.png"))
        tv.resize((1280, 720), Image.NEAREST).save(os.path.join(EV, aid, "composite_2x.png"))
    for aid, game, table, bg in (("tile_act1", "tiles/act1/tiles.png", ta, (0x1C, 0x16, 0x22, 255)),
                                 ("tile_tavern", "tiles/tavern/tiles.png", tb, (0x3A, 0x1F, 0x1A, 255))):
        atlas = Image.open(os.path.join(ART, game)).convert("RGBA")
        mk = tiling_mockup(atlas, table, 7, bg)
        mk.save(os.path.join(EV, aid, "tiling_mockup_1x.png"))
        mk.resize((mk.width * 4, mk.height * 4), Image.NEAREST).save(os.path.join(EV, aid, "tiling_mockup_4x.png"))
    cast = Image.new("RGBA", (6 * 104 - 8, 96), N3)
    for i, n in enumerate(CAST):
        cast.alpha_composite(Image.open(os.path.join(ART, f"portraits/{n}.png")).convert("RGBA"), (i * 104, 0))
    dm = dialogue_mock()
    for n in CAST:
        cast.save(os.path.join(EV, f"portrait_{n}", "cast_contact_1x.png"))
        cast.resize((cast.width * 4, 384), Image.NEAREST).save(os.path.join(EV, f"portrait_{n}", "cast_contact_4x.png"))
        dm.resize((dm.width * 2, dm.height * 2), Image.NEAREST).save(os.path.join(EV, f"portrait_{n}", "dialogue_panel_mock_2x.png"))
    with open(os.path.join(EV, "palette_check_round3.md"), "w") as f:
        f.write("\n".join(report).replace(ROOT + "/", "") + "\n")


if __name__ == "__main__":
    main()
