#!/usr/bin/env python3
"""Round 2 character build: raw sheets -> strips, sprite.json, evidence.

build.py ENTITY [--only anim,anim]
Reads specs.py (per entity: cell, anchor, prefix, sheets, anims, effects).
Every sheet goes through tools/asset-pipeline/matpix.py once (all frames),
then animations are cut from the processed frames, effects are applied
(smears, Candle flash frames, F3 glints, held frames), strips are written to
assets/art/sprites/<id>/ and evidence to production/qa/evidence/art/.
"""
import json
import math
import os
import shutil
import subprocess
import sys

from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))
TOOL = os.path.join(REPO, "tools/asset-pipeline/matpix.py")
EV = os.path.join(REPO, "production/qa/evidence/art")
TMP = "/tmp/r2/build"
sys.path.insert(0, HERE)
import specs  # noqa: E402

INK = (0x0E, 0x0A, 0x12, 255)
CANDLE = (0xF4, 0xED, 0xE1, 255)
BONE = (0xCB, 0xBF, 0xB8, 255)
STRAW = (0xF2, 0xCF, 0x8C, 255)
EMBER = (0xB3, 0x32, 0x2F, 255)
BG = (0x2E, 0x25, 0x36, 255)


def hx(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


AREAS = {}


def run_sheet(eid, sid, sh, cell, anchor):
    out = f"{TMP}/{eid}_{sid}.png"
    args = list(sh.get("args", []))
    if "area_from" in sh:  # body size from another sheet (the idle)
        args += ["--area-mat", sh["area_mat"], "--area", str(AREAS[(eid, sh["area_from"])] * sh.get("area_k", 1.0))]
    elif "area_mat" in sh:
        args += ["--area-mat", sh["area_mat"]]
    cmd = ["python3", TOOL, "strip", os.path.join(HERE, sh["config"]), os.path.join(HERE, "raw", sh["raw"]), out,
           "--cell", str(cell[0]), str(cell[1]), "--anchor", str(anchor[0]), str(anchor[1])] + args
    r = subprocess.run(cmd, capture_output=True, text=True)
    for line in r.stderr.splitlines():
        if " area median " in line and "area_from" not in sh:
            AREAS[(eid, sid)] = float(line.split(" = ")[1].split(" game")[0])
    print(r.stdout.strip(), r.stderr.strip().splitlines()[-1:] if r.stderr else "")
    if r.returncode:
        print(r.stderr)
        sys.exit(1)
    im = Image.open(out).convert("RGBA")
    return [im.crop((i * cell[0], 0, (i + 1) * cell[0], cell[1])) for i in range(im.width // cell[0])]


# ---------------------------------------------------------------- effects

def opaque(im):
    px = im.load()
    return [(x, y) for y in range(im.height) for x in range(im.width) if px[x, y][3]]


def flash(im, colour=CANDLE):
    """Art bible 4.3 / 5.5: the whole silhouette in Candle, Ink outline kept."""
    im = im.copy()
    px = im.load()
    w, h = im.size
    for x, y in opaque(im):
        edge = any(not (0 <= x + dx < w and 0 <= y + dy < h) or px[x + dx, y + dy][3] == 0
                   for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        if not edge:
            px[x, y] = colour
    return im


def recolour(im, mapping):
    im = im.copy()
    px = im.load()
    for x, y in opaque(im):
        k = px[x, y]
        if k in mapping:
            px[x, y] = mapping[k]
    return im


STEEL = {hx("6A5E6E"), hx("988C94"), hx("CBBFB8"), hx("F4EDE1")}


def blade_flash(im):
    """Heavy frame 3: the weapon flashes Candle (steel pixels to N8)."""
    return recolour(im, {c: CANDLE for c in STEEL if c != hx("6A5E6E")} | {hx("6A5E6E"): BONE})


def tip(im, colours, origin):
    pts = [(x, y) for x, y in opaque(im) if im.getpixel((x, y)) in colours]
    if not pts:
        return None
    return max(pts, key=lambda p: (p[0] - origin[0]) ** 2 + (p[1] - origin[1]) ** 2)


def smear(im, centre, r_out, a0, a1, width=4, colours=(CANDLE, STRAW)):
    """A flat crescent smear (one per swing, art bible 5.4): pixels between
    radii r_out-width..r_out and angles a0..a1 (degrees, 0 = right, 90 =
    down), only where the cell is empty. Candle body, Straw inner edge, and a
    tapered tail (thin at a0, full at a1)."""
    im = im.copy()
    px = im.load()
    w, h = im.size
    cx, cy = centre
    lo, hi = min(a0, a1), max(a0, a1)
    for y in range(h):
        for x in range(w):
            if px[x, y][3]:
                continue
            dx, dy = x - cx, y - cy
            r = math.hypot(dx, dy)
            ang = math.degrees(math.atan2(dy, dx))
            if not (lo <= ang <= hi):
                continue
            t = (ang - a0) / (a1 - a0) if a1 != a0 else 1
            wd = max(1.0, width * (0.35 + 0.65 * t))
            if r_out - wd <= r <= r_out:
                px[x, y] = colours[1] if r < r_out - wd + 1.2 and wd > 2 else colours[0]
    return im


def streak(im, y, x0, x1, thick=2):
    im = im.copy()
    px = im.load()
    for x in range(max(0, x0), min(im.width, x1)):
        for k in range(thick):
            if 0 <= y + k < im.height and not px[x, y + k][3]:
                px[x, y + k] = CANDLE if k == 0 else STRAW
    return im


def orb(im, centre, r, core=CANDLE, rim=STRAW):
    im = im.copy()
    px = im.load()
    cx, cy = centre
    for y in range(cy - r - 1, cy + r + 2):
        for x in range(cx - r - 1, cx + r + 2):
            if 0 <= x < im.width and 0 <= y < im.height:
                d = math.hypot(x - cx, y - cy)
                if d <= r - 0.6:
                    px[x, y] = core
                elif d <= r + 0.4:
                    px[x, y] = rim
    return im


def glint(im, at, colour=EMBER, size=2):
    """F3 'tell' glint (art bible 4.3): a size x size F3 core with Candle
    arms of size - 1 px (at least 1) on each side, a 4-point star."""
    im = im.copy()
    px = im.load()
    x, y = at
    arm = max(1, size - 1)
    pts = {(dx, dy): colour for dx in range(size) for dy in range(size)}
    if size > 1:
        mid = (size - 1) // 2
        for k in range(1, arm + 1):
            for dx, dy in ((-k, mid), (size - 1 + k, mid), (mid, -k), (mid, size - 1 + k)):
                pts[(dx, dy)] = CANDLE
    for (dx, dy), c in pts.items():
        if 0 <= x + dx < im.width and 0 <= y + dy < im.height:
            px[x + dx, y + dy] = c
    return im


def shift(im, dx, dy):
    out = Image.new("RGBA", im.size, (0, 0, 0, 0))
    out.paste(im, (dx, dy), im)
    return out


def torso_box(im):
    bb = im.getbbox()
    return bb


def apply(op, frames, i, ctx):
    name = op[0]
    f = frames[i]
    if name == "flash":
        return flash(f)
    if name == "blade_flash":
        return blade_flash(f)
    if name == "smear":
        # ("smear", (cx, cy) or None, r, a0, a1[, width])
        _, c, r, a0, a1 = op[:5]
        wd = op[5] if len(op) > 5 else 4
        return smear(f, c, r, a0, a1, wd)
    if name == "auto_smear":
        # ("auto_smear", prev_frame_index, width[, pivot_dy]): crescent from the
        # blade tip of the previous key to this one, around the shoulder
        prev = ctx["src"][op[1]]
        bb = f.getbbox()
        pivot = (ctx["anchor"][0] + 2, bb[1] + (op[3] if len(op) > 3 else 12))
        wpn = ctx.get("weapon", STEEL)
        t0, t1 = tip(prev, wpn, pivot), tip(f, wpn, pivot)
        a0 = math.degrees(math.atan2(t0[1] - pivot[1], t0[0] - pivot[0]))
        a1 = math.degrees(math.atan2(t1[1] - pivot[1], t1[0] - pivot[0]))
        r = math.hypot(t1[0] - pivot[0], t1[1] - pivot[1]) + 1
        span = op[4] if len(op) > 4 else 130
        if abs(a1 - a0) > span:
            a0 = a1 - span if a1 > a0 else a1 + span
        return smear(f, pivot, r, a0, a1, op[2], ctx.get("smear_cols", (CANDLE, STRAW)))
    if name == "auto_streak":
        # ("auto_streak", length): a 2 px Candle/Straw streak along the top of
        # an extended blade, ending just past the tip
        bb = f.getbbox()
        t = tip(f, ctx.get("weapon", STEEL), (ctx["anchor"][0], bb[1] + 14))
        return streak(f, t[1] - 2, t[0] - op[1], t[0] + 3)
    if name == "auto_orb":
        # ("auto_orb", radius, dx): a round Candle spark in front of the
        # leading hand (rightmost pixel of the chest band)
        bb = f.getbbox()
        px = f.load()
        best = None
        for y in range(bb[1] + 13, bb[1] + 24):
            for x in range(f.width - 1, -1, -1):
                if px[x, y][3]:
                    if best is None or x > best[0]:
                        best = (x, y)
                    break
        return orb(f, (best[0] + op[2], best[1]), op[1])
    if name == "glint_top":
        # ("glint_top", [hex, ...]): F3 glint on the topmost pixel of the
        # weapon colours (art bible 4.3 tell)
        cols = {hx(c) for c in op[1]}
        pts = [(x, y) for x, y in opaque(f) if f.getpixel((x, y)) in cols]
        x, y = min(pts, key=lambda p: (p[1], -p[0]))
        n = op[2] if len(op) > 2 else 2
        return glint(f, (x - (n - 1) // 2, y + 1), size=n)
    if name == "glint_right":
        # ("glint_right", [hex, ...]): F3 glint on the frontmost (rightmost)
        # pixel of the given colours: an arrow tip, a snout
        cols = {hx(c) for c in op[1]}
        pts = [(x, y) for x, y in opaque(f) if f.getpixel((x, y)) in cols]
        x, y = max(pts, key=lambda p: (p[0], -p[1]))
        n = op[2] if len(op) > 2 else 2
        return glint(f, (x - 1, y - (n - 1) // 2), size=n)
    if name == "glint_at":
        return glint(f, op[1])
    if name == "streak":
        return streak(f, *op[1:])
    if name == "orb":
        return orb(f, op[1], op[2])
    if name == "glint":
        return glint(f, op[1], size=op[2] if len(op) > 2 else 2)
    if name == "shift":
        return shift(f, op[1], op[2])
    if name == "recolour":
        return recolour(f, {hx(k): hx(v) for k, v in op[1].items()})
    raise ValueError(name)


# --------------------------------------------------------------- evidence

def evidence(eid, anim, fname, strip, n, cell, anchor, ms, raw):
    d = f"{EV}/{eid}_{anim}"
    os.makedirs(d, exist_ok=True)
    for old in os.listdir(d):
        if old.endswith(".png") and old not in ("preview_4x.png", "contact.png"):
            os.remove(os.path.join(d, old))
    strip.save(f"{d}/{fname}")
    if raw:
        shutil.copy(raw, f"{d}/raw.jpg")
    cw, ch = cell
    bg = Image.new("RGBA", strip.size, BG)
    bg.alpha_composite(strip)
    bg.resize((strip.width * 4, strip.height * 4), Image.NEAREST).save(f"{d}/preview_4x.png")
    sep = 2
    con = Image.new("RGBA", (n * (cw + sep), ch), (0x1C, 0x16, 0x22, 255))
    for i in range(n):
        b = Image.new("RGBA", (cw, ch), BG)
        b.alpha_composite(strip.crop((i * cw, 0, (i + 1) * cw, ch)))
        # baseline guide (Dusk) outside the sprite, never in the source PNG
        for x in range(cw):
            if b.getpixel((x, anchor[1]))[:3] == BG[:3]:
                if x % 2 == 0:
                    b.putpixel((x, anchor[1]), (0x46, 0x3B, 0x4F, 255))
        con.paste(b, (i * (cw + sep), 0))
    con.resize((con.width * 4, con.height * 4), Image.NEAREST).save(f"{d}/contact.png")
    frames = []
    for i in range(n):
        b = Image.new("RGBA", (cw, ch), BG)
        b.alpha_composite(strip.crop((i * cw, 0, (i + 1) * cw, ch)))
        frames.append(b.convert("RGB").resize((cw * 4, ch * 4), Image.NEAREST))
    frames[0].save(f"{d}/anim_4x.gif", save_all=True, append_images=frames[1:], duration=ms, loop=0)


def main():
    eid = sys.argv[1]
    only = set(sys.argv[3].split(",")) if len(sys.argv) > 3 and sys.argv[2] == "--only" else None
    sp = specs.SPECS[eid]
    cell, anchor = sp["cell"], sp["anchor"]
    os.makedirs(TMP, exist_ok=True)
    sheets = {sid: run_sheet(eid, sid, sh, cell, anchor) for sid, sh in sp["sheets"].items()
              if not only or any(a.get("sheet") == sid for k, a in sp["anims"].items() if k in only)}
    out_dir = f"{REPO}/assets/art/sprites/{eid}"
    os.makedirs(out_dir, exist_ok=True)
    spec_path = out_dir + "/sprite.json"
    sj = json.load(open(spec_path)) if os.path.exists(spec_path) and only else {"anims": {}}
    if not only:
        for f in os.listdir(out_dir):
            if f.endswith(".png") or f.endswith(".png.import"):
                os.remove(os.path.join(out_dir, f))
    strips = []
    wpn = {hx(c) for c in sp["weapon"]} if "weapon" in sp else STEEL
    smc = (CANDLE, hx(sp["smear_inner"])) if "smear_inner" in sp else (CANDLE, STRAW)
    for anim, a in sp["anims"].items():
        if only and anim not in only:
            continue
        src = sheets[a["sheet"]]
        frames = []
        for k in a["frames"]:
            ctx = {"src": src, "anchor": anchor, "weapon": wpn, "smear_cols": smc}
            base = k[0] if isinstance(k, tuple) else k
            # "sheet:index" takes a frame from another sheet of the entity
            pick = sheets[base.split(":")[0]][int(base.split(":")[1])] if isinstance(base, str) else src[base]
            if isinstance(k, tuple):  # (index, op, op...) : derived frame
                f = pick
                tmp = [f]
                for op in k[1:]:
                    tmp[0] = apply(op, tmp, 0, ctx)
                frames.append(tmp[0])
            else:
                frames.append(pick)
        n = len(frames)
        ms = a["ms"]
        assert len(ms) == n, (anim, n, len(ms))
        strip = Image.new("RGBA", (cell[0] * n, cell[1]), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f, (i * cell[0], 0))
        label = a.get("label", anim.replace("_", "-"))
        fname = f"{sp['prefix']}_{label}_strip{n:02d}.png"
        strip.save(f"{out_dir}/{fname}")
        sj["anims"][anim] = {"file": fname, "frames": n, "fps": round(1000 * n / sum(ms), 2),
                             "loop": a["loop"], "frame_ms": ms}
        raw = os.path.join(HERE, "raw", sp["sheets"][a["sheet"]]["raw"])
        evidence(eid, anim, fname, strip, n, cell, anchor, ms, raw)
        strips.append(f"{out_dir}/{fname}")
        print(f"{anim}: {n} frames -> {fname}")
    sj["cell"] = cell
    sj["anchor"] = anchor
    order = list(sp["anims"].keys())
    sj = {"cell": cell, "anchor": anchor, "anims": {k: sj["anims"][k] for k in order if k in sj["anims"]}}
    json.dump(sj, open(spec_path, "w"), indent=2)
    print("wrote", spec_path)


if __name__ == "__main__":
    main()
