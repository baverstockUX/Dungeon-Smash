#!/usr/bin/env python3
"""Round 3 character build (A1).

build_r3.py ENTITY [ENTITY ...]

The round 2 raws and sheet settings (a1_r2/specs.py) are reused, so ids,
cells, anchors, frame counts and timings stay the same. What changes:

1. matpix.py runs with *marker* ramps: every material renders in its own
   unique intermediate colours, and selective interior lines in a marker of
   their own, so the material map reaching step 2 is exact (no guessing
   which brown is wood and which is leather).
2. volshade.py re-shades every material as a top-lit volume with the final
   ramp from cfg/<id>.json (3 tones plus a highlight), keeps the source's
   selective lines, and adds the rim light (art bible 4.6).
3. Per-entity hooks (hooks.py) make the critic fixes that need a hand:
   club size, eye size, rat separation, smear frames, volume locks.
4. Effects from round 2 (flash, glint, smear) are applied on the final
   colours, then strips, sprite.json and evidence are written.

The Cellar Archer is new (R3-1..3) and built in archer.py; the Newcomer
keeps its round 2 pixels and only gets the extended Straw rim (hooks.py).
"""
import json
import os
import sys

import numpy as np
from PIL import Image

import common as cm
from common import vs

sys.path.insert(0, os.path.join(cm.REPO, "assets/art/_wip/a1_r2"))
import build as b2  # noqa: E402  (round 2 effects and evidence)
import specs  # noqa: E402

import hooks  # noqa: E402

TMP = "/tmp/r3/build"
b2.TMP = TMP
R2DIR = os.path.join(cm.REPO, "assets/art/_wip/a1_r2")
OUT = os.path.join(cm.REPO, "assets/art/sprites")


def marker(i, t):
    return "%02X%02X%02X" % (16 + 9 * i, 230 - 40 * t, 77)


def line_marker(i):
    return "%02X%02X%02X" % (16 + 9 * i, 250, 99)


def marker_configs(eid):
    """matpix config with marker ramps, and the matching volshade config."""
    src = json.load(open(os.path.join(R2DIR, eid + ".json")))
    fin = json.load(open(os.path.join(cm.HERE, "cfg", eid + ".json")))
    mk = json.loads(json.dumps(src))
    mk["rim"] = None
    mk["lock_colours"] = {}
    vmats = {}
    for i, (name, m) in enumerate(src["materials"].items()):
        if m.get("as_ink") or m.get("as_clear"):
            continue
        cols = [marker(i, t) for t in range(len(m["ramp"]))]
        mk["materials"][name]["ramp"] = cols
        mk["lock_colours"][name] = line_marker(i)
        f = dict(fin["materials"].get(name, {"ramp": m["ramp"]}))
        f["colours"] = cols
        f["line_colours"] = [line_marker(i)]
        if m.get("emissive"):
            f["emissive"] = True
        vmats[name] = f
    vc = {k: v for k, v in fin.items() if k != "materials"}
    vc["materials"] = vmats
    vc.pop("old_rim", None)
    vc["edge_keep"] = False  # every pixel is a marker colour here; effects come later
    os.makedirs(TMP, exist_ok=True)
    p = os.path.join(TMP, eid + "_mk.json")
    json.dump(mk, open(p, "w"), indent=1)
    return p, vs.Cfg(vc)


def build_entity(eid):
    sp = json.loads(json.dumps(specs.SPECS[eid], default=list))
    sp = specs.SPECS[eid]
    cell, anchor = sp["cell"], sp["anchor"]
    mkpath, vc = marker_configs(eid)
    hk = hooks.HOOKS.get(eid, hooks.Base)(eid, vc, sp)
    sheets = {}
    for sid, sh in sp["sheets"].items():
        sh = dict(sh)
        sh["config"] = mkpath
        frames = b2.run_sheet(eid, sid, sh, cell, anchor)
        out = []
        for i, f in enumerate(frames):
            arr = np.array(f.convert("RGBA"))
            out.append(Image.fromarray(hk.frame(sid, i, arr)))
        sheets[sid] = out
    out_dir = os.path.join(OUT, eid)
    sj_old = json.load(open(os.path.join(out_dir, "sprite.json")))
    for fn in os.listdir(out_dir):
        if fn.endswith(".png"):
            os.remove(os.path.join(out_dir, fn))  # .png.import files are left for Godot
    sj = {"cell": cell, "anchor": anchor, "anims": {}}
    wpn = {b2.hx(c) for c in sp["weapon"]} if "weapon" in sp else b2.STEEL
    smc = (b2.CANDLE, b2.hx(sp["smear_inner"])) if "smear_inner" in sp else (b2.CANDLE, b2.STRAW)
    for anim, a in hk.anims().items():
        src = sheets[a["sheet"]]
        frames = []
        for k in a["frames"]:
            ctx = {"src": src, "anchor": anchor, "weapon": wpn, "smear_cols": smc}
            base = k[0] if isinstance(k, tuple) else k
            pick = sheets[base.split(":")[0]][int(base.split(":")[1])] if isinstance(base, str) else src[base]
            f = pick
            if isinstance(k, tuple):
                tmp = [f]
                for op in k[1:]:
                    tmp[0] = hk.effect(op, tmp, ctx) or b2.apply(op, tmp, 0, ctx)
                f = tmp[0]
            frames.append(f)
        frames = hk.post_anim(anim, frames)
        n = len(frames)
        ms = a["ms"]
        assert len(ms) == n, (anim, n, len(ms))
        strip = Image.new("RGBA", (cell[0] * n, cell[1]), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f, (i * cell[0], 0))
        label = a.get("label", anim.replace("_", "-"))
        fname = f"{sp['prefix']}_{label}_strip{n:02d}.png"
        assert fname == sj_old["anims"][anim]["file"], (fname, sj_old["anims"][anim]["file"])
        strip.save(os.path.join(out_dir, fname))
        sj["anims"][anim] = {"file": fname, "frames": n, "fps": round(1000 * n / sum(ms), 2),
                             "loop": a["loop"], "frame_ms": ms}
        raw = os.path.join(R2DIR, "raw", sp["sheets"][a["sheet"]]["raw"])
        b2.evidence(eid, anim, fname, strip, n, cell, anchor, ms, raw)
        print(f"{eid} {anim}: {n} frames -> {fname}")
    json.dump(sj, open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)


def write_strips(eid, prefix, anims_frames, cell, anchor, raws):
    """For entities built outside the marker path (archer, newcomer)."""
    out_dir = os.path.join(OUT, eid)
    sj_old = json.load(open(os.path.join(out_dir, "sprite.json")))
    sj = {"cell": cell, "anchor": anchor, "anims": {}}
    for anim, frames in anims_frames.items():
        old = sj_old["anims"][anim]
        n = len(frames)
        assert n == old["frames"], (anim, n)
        strip = Image.new("RGBA", (cell[0] * n, cell[1]), (0, 0, 0, 0))
        for i, f in enumerate(frames):
            strip.paste(f if isinstance(f, Image.Image) else Image.fromarray(f), (i * cell[0], 0))
        strip.save(os.path.join(out_dir, old["file"]))
        sj["anims"][anim] = old
        b2.evidence(eid, anim, old["file"], strip, n, cell, anchor, old["frame_ms"], raws.get(anim))
        print(f"{eid} {anim}: {n} frames -> {old['file']}")
    json.dump(sj, open(os.path.join(out_dir, "sprite.json"), "w"), indent=2)


def build_archer():
    import archer
    fr = archer.build()
    im = lambda a: Image.fromarray(a)  # noqa: E731
    fr["windup"][0] = np.array(b2.flash(im(fr["windup"][0])))
    fr["windup"][1] = np.array(b2.flash(im(fr["windup"][1])))
    fr["hurt"][0] = np.array(b2.flash(im(fr["hurt"][0])))
    fr["attack"][0] = np.array(archer.release_streak(fr["attack"][0]))
    raw = lambda s: os.path.join(cm.HERE, "raw", f"cellar_archer_{s}.jpg")  # noqa: E731
    raws = {"idle": raw("a"), "move": raw("a"), "windup": raw("b"), "attack": raw("b"), "hurt": raw("c"), "death": raw("c")}
    write_strips("cellar_archer", "enemy_cellar-archer", fr, [96, 80], [48, 79], raws)


def build_newcomer():
    sj = json.load(open(os.path.join(cm.R2, "newcomer", "sprite.json")))
    c = cm.cfg("newcomer")
    fr = {a: [hooks.newcomer_rim(f, c) for f in cm.r2("newcomer", a)] for a in sj["anims"]}
    spn = specs.SPECS["newcomer"]
    raws = {a: os.path.join(R2DIR, "raw", spn["sheets"][spn["anims"][a]["sheet"]]["raw"]) for a in sj["anims"]}
    write_strips("newcomer", "char_newcomer", fr, sj["cell"], sj["anchor"], raws)


if __name__ == "__main__":
    for e in sys.argv[1:]:
        if e == "cellar_archer":
            build_archer()
        elif e == "newcomer":
            build_newcomer()
        else:
            build_entity(e)
