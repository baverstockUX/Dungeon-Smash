"""Per-entity round 3 fixes (critic-characters-round2.md), applied on the
material map before shading (frame hooks) or on finished frames (post)."""
import math

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import common as cm
from common import vs, C

T, INK = cm.T, cm.INK
CANDLE, BONE, STRAW = C("F4EDE1"), C("CBBFB8"), C("F2CF8C")
ASH, PEWTER = C("6A5E6E"), C("988C94")


def lead_two_flash(anims):
    """Art bible 4.3: Candle flash for 2 frames, then the F3 glint."""
    w = anims["windup"]
    fr = list(w["frames"])
    f1 = fr[1]
    if not (isinstance(f1, tuple) and ("flash",) in f1[1:]):
        fr[1] = (f1, ("flash",)) if not isinstance(f1, tuple) else f1 + (("flash",),)
    w = dict(w, frames=fr)
    return dict(anims, windup=w)


class Base:
    pairs = ()

    def __init__(self, eid, vc, sp):
        self.eid, self.c, self.sp = eid, vc, sp

    def idx(self, n):
        return self.c.idx(n)

    def lab_hook(self, sid, i, lab):
        return lab

    def frame(self, sid, i, arr):
        return cm.run(arr, self.c, hook=lambda lab: self.lab_hook(sid, i, lab),
                      pairs=self.c.raw.get("pairs", self.pairs), post=lambda img, lab: self.post_frame(sid, i, img, lab))

    def post_frame(self, sid, i, img, lab):
        return img

    def anims(self):
        return lead_two_flash(self.sp["anims"])

    def effect(self, op, tmp, ctx):
        return None

    def post_anim(self, anim, frames):
        return lock_x(frames) if anim == "idle" else frames

    def post_anim_base(self, anim, frames):
        return Base.post_anim(self, anim, frames)


def torso_x(a):
    op = a[..., 3] > 0
    ys = np.where(op.any(axis=1))[0]
    top, bot = ys[0], ys[-1]
    h = bot - top + 1
    band = op.copy()
    band[: top + int(0.25 * h)] = False
    band[top + int(0.6 * h):] = False
    return np.where(band)[1].mean()


def lock_x(frames):
    """Volume lock: every idle frame shifted so its torso centroid sits on
    frame 0's (the body breathes, it does not slide)."""
    arrs = [_arr(f) for f in frames]
    x0 = torso_x(arrs[0])
    out = []
    for a in arrs:
        d = int(round(x0 - torso_x(a)))
        out.append(Image.fromarray(np.roll(a, d, axis=1) if d else a))
    return out


def keep_front_eyes(lab, eye, into, max_px=2, reach=4):
    """F3 only for eyes: an F3 cluster is kept only if transparency or Ink
    lies within `reach` px in front of it (a snout or face edge), then it is
    cut to max_px."""
    h, w = lab.shape
    comp, n = ndi.label(lab == eye, np.ones((3, 3)))
    for k in range(1, n + 1):
        ys, xs = np.where(comp == k)
        y, x = ys[np.argmax(xs)], xs.max()
        front = any(lab[y, min(w - 1, x + d)] in (T, INK) for d in range(1, reach + 1))
        if not front:
            lab[comp == k] = into
    return cm.limit_emissive(lab, eye, into, max_px)


def squash(lab, h_to):
    """Vertical-only rescale of the figure so it stands h_to px tall (feet
    on the baseline): holds the idle within the volume lock."""
    ys = np.where((lab != T).any(axis=1))[0]
    top, bot = ys[0], ys[-1]
    hh = bot - top + 1
    if hh <= h_to:
        return lab
    s = h_to / hh
    out = np.full_like(lab, T)
    for y in range(bot - h_to + 1, bot + 1):
        sy = int(round(bot - (bot - y) / s))
        out[y] = lab[min(max(sy, 0), lab.shape[0] - 1)]
    return out


# ------------------------------------------------------------------ grunt

class Grunt(Base):
    """Club 1.4x (about 1.5 heads, Section 3), eye 2 px, skin as one top-lit
    volume, Bone rim on head, hump and club."""

    def lab_hook(self, sid, i, lab):
        sk, wd, ey = self.idx("skin"), self.idx("wood"), self.idx("eye")
        lab = keep_front_eyes(lab, ey, sk, 2, 6)
        comp, n = ndi.label(lab == wd, np.ones((3, 3)))
        if n and (lab == sk).any():
            sizes = ndi.sum(np.ones_like(comp), comp, range(1, n + 1))
            k = 1 + int(np.argmax(sizes))
            if sizes[k - 1] > 12:
                club = comp == k
                dsk = ndi.distance_transform_edt(lab != sk)
                d = np.where(club, dsk, 1e9)
                py, px = np.unravel_index(np.argmin(d), d.shape)
                tmp = np.where(club, wd, np.where(lab == wd, -9, lab))
                tmp = cm.scale_part(tmp, wd, 1.4, (int(px), int(py)))
                added = (tmp == wd) & ~club
                keep = ndi.binary_opening(tmp == wd, np.ones((3, 3)))
                tmp[added & ~keep] = T
                lab = np.where(tmp == -9, wd, tmp)
                self._crop_to_cell(lab)
        return vs.drop_small(lab, sk, 4)

    @staticmethod
    def _crop_to_cell(lab):
        lab[0, :] = T
        lab[:, 0] = T
        lab[:, -1] = T


# ----------------------------------------------------------------- caster

class Caster(Base):
    """Eye 2 px; lit robe M3/M4 (cfg ramp); hurt leans back 3 px."""

    def lab_hook(self, sid, i, lab):
        ro, ey = self.idx("robe"), self.idx("eye")
        lab = one_eye(lab, ey, ro)
        if (sid == "ch" and i == 0) or (sid == "c" and i == 1):
            lab = shear(lab, -4 if sid == "ch" else -3)
        return lab


def one_eye(lab, ey, into, max_px=2):
    """A single eye: the front-most F3 cluster, cut to max_px."""
    comp, n = ndi.label(lab == ey, np.ones((3, 3)))
    if n > 1:
        best = max(range(1, n + 1), key=lambda k: np.where(comp == k)[1].max())
        lab[(comp > 0) & (comp != best)] = into
    return cm.limit_emissive(lab, ey, into, max_px)


def shear(lab, k):
    """Lean the figure: the top moves k px (negative = backwards, the
    figures face right), the feet stay put."""
    ys = np.where((lab != T).any(axis=1))[0]
    top, bot = ys[0], ys[-1]
    out = np.full_like(lab, T)
    for y in range(lab.shape[0]):
        f = (bot - y) / max(1, bot - top)
        d = int(round(k * f))
        row = lab[y]
        if d >= 0:
            out[y, d:] = row[:lab.shape[1] - d]
        else:
            out[y, :d] = row[-d:]
    return out


# ------------------------------------------------------------------ brute

class Brute(Base):
    """Eye 2 px and no stray F3; skin specks merged; near arm separated from
    the barrel by a dark wood line (pairs); idle held within 2 px; a smear
    frame and a dust burst on the slam."""

    def lab_hook(self, sid, i, lab):
        sk, wd, ey = self.idx("skin"), self.idx("wood"), self.idx("eye")
        lab = keep_front_eyes(lab, ey, sk, 2, 5)
        lab = vs.drop_small(lab, sk, 6)
        lab = vs.drop_small(lab, wd, 4)
        if sid == "a" and i in (1, 2):
            lab = squash(lab, 73)
        return lab

    def post_anim(self, anim, frames):
        frames = self.post_anim_base(anim, frames)
        if anim == "attack":
            frames = list(frames)
            frames[0] = slam_smear(frames[0])
            frames[1] = dust(frames[1])
        return frames


def _arr(im):
    return np.array(im.convert("RGBA")) if isinstance(im, Image.Image) else im


def slam_smear(im):
    """One crescent smear (art bible 5.4) from overhead down to the ground in
    front of the brute: Candle body, Bone inner edge, tapered start."""
    a = _arr(im)
    x0, y0, x1, y1 = cm.bbox(a)
    cx, cy = (x0 + x1) // 2 + 4, y0 + 10
    r = min(y1 - cy, 44)
    return Image.fromarray(np.array(__import__("build").smear(Image.fromarray(a), (cx, cy), r, -95, 55, 14, (CANDLE + (255,), BONE + (255,)))))


def dust(im):
    """Dust burst at the slam's contact: three flat Bone and Pewter puffs on
    the ground in front, with Ink outlines (a hit effect, not a smear)."""
    a = _arr(im).copy()
    x0, y0, x1, y1 = cm.bbox(a)
    base = y1
    pts = []
    for (dx, r) in ((x1 + 6, 6), (x1 + 17, 4), (x1 - 8, 4), (x0 - 5, 3)):
        for y in range(base - 2 * r, base + 1):
            for x in range(dx - r - 1, dx + r + 2):
                if (x - dx) ** 2 + ((y - (base - r)) * 1.2) ** 2 <= r * r + 0.5 and not cm.opaque(a, x, y):
                    cm.put(a, x, y, BONE if y < base - r else PEWTER)
                    pts.append((x, y))
    cm.ink_around(a, pts)
    return Image.fromarray(a)


# ------------------------------------------------------------------- rats

class Rats(Base):
    """F3 for eyes only; rats separated by W1 lines from the source plus a
    W1 line where a rat's body overlaps the one behind it; the rear rats in
    mould-matted fur (M ramp), the front rat lightest; death scatters."""

    def lab_hook(self, sid, i, lab):
        fu, ey = self.idx("fur"), self.idx("eye")
        lab = keep_front_eyes(lab, ey, fu, 2, 4)
        return lab

    def post_frame(self, sid, i, img, lab):
        return rat_tint(img, lab, self.c)

    def post_anim(self, anim, frames):
        frames = self.post_anim_base(anim, frames)
        if anim == "death":
            frames = scatter(frames)
        return frames


FUR = [C("3A1F1A"), C("5C3324"), C("85502F"), C("B07444")]
MOULD_FUR = [C("1B1A10"), C("36341C"), C("5C5A2A"), C("8A8638")]


def rat_parts(a):
    """Front rat versus the rats behind it. The front rat is the lowest,
    right-most body: its visible back (from the snout leftwards until the
    silhouette jumps up where a rear rat overlaps it) gives its height; its
    body is taken as a half ellipse on the ground of about 0.55 of the pack
    length. Returns (front mask, rear mask) over the opaque pixels."""
    op = a[..., 3] > 0
    if not op.any():
        return op, op
    body = ndi.binary_opening(op, np.ones((3, 3)))
    x0, y0, x1, y1 = cm.bbox(np.dstack([a[..., :3], (body * 255).astype(np.uint8)]))
    top = {x: np.where(body[:, x])[0].min() for x in range(x0, x1 + 1) if body[:, x].any()}
    xs = sorted(top)
    xr = xs[-1]
    xo, prev = xr, top[xr]
    for x in reversed(xs[:-1]):
        if top[x] < prev - 2:
            break
        xo, prev = x, top[x]
    ytop = min(top[x] for x in range(xo, xr + 1))
    L = max(10, int(0.55 * (xr - x0 + 1)))
    cx, cy = xr - L / 2.0, y1 + 0.5
    ax, ay = L / 2.0 + 0.5, max(4.0, y1 - ytop + 1.0)
    yy, xx = np.mgrid[0:a.shape[0], 0:a.shape[1]]
    inside = ((xx - cx) / ax) ** 2 + ((yy - cy) / ay) ** 2 <= 1.0
    # the head end: everything right of the body centre below the back line
    inside |= (xx >= cx) & (yy >= ytop - 1)
    front = op & inside & (xx >= xr - L - 1)
    # the front rat's tail and anything right of its rump stays with it
    rear = op & ~front
    return front, rear


def rat_tint(img, lab, c):
    """Rear rats in mould-matted fur (same ramp position on the M ramp) and
    a W1 line where the front rat's back crosses them (8.2: the darkest
    local tone, not Ink). The front rat stays the lightest."""
    front, rear = rat_parts(img)
    if rear.sum() < 20 or front.sum() < 20:
        return img
    out = img.copy()
    # one step darker on the M ramp: the rear rats sit behind, the front
    # rat stays the lightest
    lut = {C("3A1F1A"): C("1B1A10"), C("5C3324"): C("1B1A10"), C("85502F"): C("36341C"),
           C("B07444"): C("5C5A2A"), C("D9A066"): C("8A8638")}
    ys, xs = np.where(rear)
    for y, x in zip(ys, xs):
        col = tuple(int(v) for v in img[y, x, :3])
        if col in lut:
            out[y, x] = lut[col] + (255,)
    # separation: rear pixels touching the front rat, drawn in M1
    fr = np.pad(front, 1)
    h, w = front.shape
    near = np.zeros_like(front)
    for dx, dy in vs.N4:
        near |= fr[1 + dy:1 + dy + h, 1 + dx:1 + dx + w]
    line = rear & near
    for y, x in zip(*np.where(line)):
        col = tuple(int(v) for v in out[y, x, :3])
        if col != vs.INK_RGB and col != C("B3322F"):
            out[y, x] = MOULD_FUR[0] + (255,)
    return out


def scatter(frames):
    """Death: the pack breaks up. From frame 3 the front rat slides forward
    and the rear rats back, each keeping its own outline, so the pile ends
    as separate bodies rather than one flattened lump."""
    out = []
    n = len(frames)
    for i, f in enumerate(frames):
        a = _arr(f)
        if i < 2:
            out.append(Image.fromarray(a))
            continue
        front, rear = rat_parts(a)
        t = (i - 1) / (n - 2)
        res = np.zeros_like(a)
        pts_all = []
        for mask, dx in ((rear, -int(round(9 * t))), (front, int(round(8 * t)))):
            part = np.where(mask[..., None], a, 0)
            if False:
                ys = np.where(mask.any(axis=1))[0]
                if len(ys):
                    seg = part[ys[0]:ys[-1] + 1][::-1].copy()
                    part[ys[0]:ys[-1] + 1] = seg
            part = np.roll(part, dx, axis=1)
            m = part[..., 3] > 0
            res[m] = part[m]
            pts_all.append([(x, y) for y, x in zip(*np.where(m))])
        for pts in pts_all:
            cm.ink_around(res, pts)
        out.append(Image.fromarray(res))
    return out


# ----------------------------------------------------------------- warden

class Warden(Base):
    """Clean hand-placed forms: material map majority-smoothed and specks
    merged; moss only in deliberate patches on the lit top; coat shaded
    Soot to Ash (darker than the Act 1 stone, lit planes above it); 2 px
    act-colour rim on head and shoulders; walk scaled to the idle's height;
    eyes 2 px each."""

    def lab_hook(self, sid, i, lab):
        co, le, me, mo, ey = (self.idx(n) for n in ("coat", "leather", "metal", "mould", "eye"))
        if sid == "c" and i <= 5:
            lab = scale_with_lines(lab, 0.905, self.sp["anchor"], self.c)
        if sid == "a":
            lab = squash(lab, 144)  # idle breathing held to 143-144 px (round 2: 143-152)
        lab = vs.mode_smooth(lab, 2, mats=[co, le, mo])
        for m, n in ((mo, 30), (me, 10), (le, 30), (co, 30)):
            lab = vs.drop_small(lab, m, n)
        lab = moss_on_top(lab, mo, co)
        lab = cm.limit_emissive(lab, ey, me, 4)
        return lab


def scale_with_lines(lab, s, anchor, c):
    out = cm.scale_map(lab, s, anchor)
    oi = getattr(c, "orig_idx", None)
    if oi is not None:
        c.orig_idx = cm.scale_map(oi, s, anchor)
    return out


def moss_on_top(lab, mo, into):
    """Moss patches below the figure's upper 55 % become coat (moss sits on
    lit, upward-facing cloth only)."""
    ys = np.where((lab != T).any(axis=1))[0]
    if not len(ys):
        return lab
    lim = ys[0] + 0.55 * (ys[-1] - ys[0])
    comp, n = ndi.label(lab == mo)
    for k in range(1, n + 1):
        yy, _ = np.where(comp == k)
        if yy.mean() > lim:
            lab[comp == k] = into
    return lab


# --------------------------------------------------------------- newcomer

def newcomer_rim(fr, c):
    """Round 2 pixels kept; the Straw rim (4.6 rule 3) is extended from the
    hair to the shoulders and outer arm. Only pixels directly inside the Ink
    outline change, and only on the tunic, skin and hair."""
    if vs.is_flash(fr):
        return fr
    lab, keep = vs.parse(fr, c)
    img = vs.rim(fr, lab, c)
    # never overwrite an existing Straw/Honey scarf or a highlight
    return img


HOOKS = {"cellar_grunt": Grunt, "mould_caster": Caster, "barrel_brute": Brute,
         "rat_swarm": Rats, "cellar_warden": Warden}
