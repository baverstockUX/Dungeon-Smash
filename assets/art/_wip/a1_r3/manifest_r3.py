#!/usr/bin/env python3
"""Writes assets/art/manifest-characters.md for round 3 (tables from
sprite.json; generation columns carried from round 2 except the archer)."""
import json, os, re
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, "../../../.."))
MAN = os.path.join(REPO, "assets/art/manifest-characters.md")
old = open(MAN).read()

# round 2 rows: (entity, anim) -> (generation cell, prompt cell)
rows, ent = {}, None
for line in old.splitlines():
    m = re.match(r"## (\w+) \(", line)
    if m:
        ent = m.group(1)
    m = re.match(r"\| (\w+) \| `[^`]+` \|.*\| (`[^|]+`[^|]*) \| ([^|]+) \|$", line)
    if m and ent:
        rows[(ent, m.group(1))] = (m.group(2).strip(), m.group(3).strip())

ARCHER = {
    "a": ("`lU2PtQe0YjomPK4LKpCT` (R3-1)", "t2i: hunched hooded poacher, mouldy cape, quiver, tall bow; row of 4 idle, row of 6 walk"),
    "b": ("`HkmwFBa3EWi49XQUPVwc` (R3-2)", "Change: 3 tell frames (reach to quiver, nock and half draw, full draw with red glint on the tip), 4 attack frames (release, follow-through, lower, idle)"),
    "c": ("`Jgr71vfEUMvrh7auLV7H` (R3-3)", "Change: 2 hurt frames (struck, stagger), 7 death frames (buckle, drop bow, fall forward, lie still)"),
}
ARCHER_SHEET = {"idle": "a", "move": "a", "windup": "b", "attack": "b", "hurt": "c", "death": "c"}

E = [
 ("newcomer", "The Newcomer (player, 46 px)", "8.1", "P8.5 S8 T9 O8 C8 L7.5 V8 St8 A8 Or8",
  "Round 2 pixels kept (it passed at 8.0). Change: the Straw W6 rim now runs inside the outline on the head, the back of the hair, the shoulders and the outer arm in every upright frame (art bible 4.6 rule 3), not only on top of the hair (rim share in idle frame 0: 7.5 % of pixels). Nothing else was touched. Still weak, as the critic noted: few Damp C4 lights on the tunic, the idle scarf and rear arm share Honey values, Heavy frame 3 hides the head."),
 ("cellar_grunt", "Cellar Grunt (40 px)", "7.6", "P8 S8 T8 O8 C7.5 L7.5 V7.5 St7.5 A7.5 Or7",
  "Re-shaded as one top-lit volume per material: M5 on the head, hump and top of the belly, M4 mid, M3 under the belly, an M6 highlight cluster on the crown; the club is a clean W2 to W4 ramp with a W5 highlight. Bone N7 rim on head, hump and the top of the club. Club scaled 1.4 times about the hand (about 1.5 heads, Section 3). Candle flash now on windup frames 1 and 2 (bible 4.3), then the F3 glint frame. Eye 2 px. Weak: the arm over the belly is no longer drawn (the source mottle carried it; the new volume shading does not), so the body reads as one smooth pear; the enlarged club makes the bounding box 40 to 44 px in idle and walk (body still 40)."),
 ("cellar_archer", "Cellar Archer (44 px)", "7.5", "P8 S8 T8 O7.5 C7 L7.5 V7.5 St7.5 A7 Or7.5",
  "New model (R3-1 to R3-3): a hunched, forward-leaning poacher in a deep Mould-ramp hood and ragged cape with M5 and M6 mould stains, W-ramp leather jerkin and quiver with Bone fletchings, Soot to Dusk legs, Ash face, 2 px F3 eye. Standing height 45 px with the bow (44 at the hood), was 40; Ink share is far lower (cloth and leather masses instead of limbs). The generated bow is removed and one code-drawn bow (43 px, the same parabola every frame) is placed at the grip: rest bend 3 px, half draw 4, full draw 5 with the string pulled 11 px to the cheek, a nocked arrow with an F3 head on tell frames 2 to 4 and a Candle glint on frame 4; the release frame has a Candle and Straw streak. Weak: the hurt frames had no bow in the source, so the bow is placed at the leading hand; flash frames show small gaps between bow and body; death keeps the generated (cleaned) bow lying on the ground."),
 ("mould_caster", "Mould Caster (46 px)", "7.6", "P8 S8 T8 O7.5 C7.5 L7.5 V7.5 St7.5 A7.5 Or8",
  "Robe re-shaded M2 to M4 from the top (lit hood and shoulders at M4, hem in M2), Bone rim on the hood and shoulders; spore sacs stay emissive (M4 to M6) and get an M2 selective line where they meet the robe, so they no longer melt into the hood. Eye cut from 3 x 5 to a 2 px glint under the hood. Hurt: frame 1 leans back 4 px, frame 2 3 px (knock-back). Weak: the robe folds are broad and the sacs still dominate the upper silhouette."),
 ("rat_swarm", "Rat Swarm (a pack of 3, 22 px)", "7.3", "P8 S7.5 T7.5 O7 C7 L7 V7 St7.5 A7 Or7.5",
  "The front rat (lowest, right-most body) keeps warm W fur and is the lightest; the rats behind are recoloured to mould-matted fur one step darker on the M ramp (M1 to M4), with an M1 selective line where the front rat's back crosses them (Act 1 tie and separation in one). F3 only on eyes: red pixels away from a snout are removed and each eye is 2 px. Bone rim along the backs. Death: from frame 3 the pack splits, the front rat sliding forward and the rear rats back, each with its own outline. Weak: the front/rear split is a geometric estimate (half ellipse), so the boundary is not always where a hand would put it; the rear rats are dark against the Act 1 floor."),
 ("barrel_brute", "Barrel Brute, Act 1 elite (72 px)", "7.8", "P8 S9 T8 O8 C7.5 L8 V8 St7.5 A7.5 Or8",
  "Skin re-shaded M3 to M5 with an M6 highlight from the top; barrel and hoops lit as one cylinder (W1 to W4); a W1 selective line where the near arm crosses the barrel. Gold F5 elite rim on the barrel top, head and down the outer arm. Idle held at 72 to 73 px (was 72 to 76). Slam: attack frame 1 carries a tapered Candle and Bone crescent from overhead to the ground in front, frame 2 a dust burst (Bone and Pewter puffs) at contact. Eye 2 px; stray F3 marks removed. Weak: the barrel's stave grain is gone (smooth wood); the windup's raised fists read a little like extra heads."),
 ("cellar_warden", "The Cellar Warden, Act 1 boss (144 px)", "7.5", "P8 S8 T8 O7.5 C7.5 L7.5 V8 St7 A7.5 Or8",
  "Material map majority-smoothed and specks merged before shading, so the forms are clean stepped shapes, not posterised blobs. Coat re-shaded Soot N2 (hem), Umbra N3, Ash N5 lit planes and a Pewter N6 highlight on the shoulders, so it no longer sits at the stone's Dusk value; moss only in deliberate patches on the lit upper cloak. 2 px M6 act-colour rim on head and shoulders. Walk frames scaled to the idle's height (146 to 148 px, were 161 to 164; the key ring scales with them); idle breathing held to 143 to 144 px (was 143 to 152). Weak: the coat folds are now broad and plain; the leather coat keeps some irregular tone bands; the eyes are small for a boss."),
]

hdr = """# Art manifest: characters (A1)

Producer A1, round 3, 2026-12-06. Game files under `assets/art/sprites/<id>/` (one horizontal strip per animation plus `sprite.json`, read by `SpriteLibrary`). **Ids, file names, cells, anchors, frame counts and timings are unchanged from round 2** (sprite.json rewritten with the same values). Evidence per animation under `production/qa/evidence/art/<id>_<anim>/`: `raw.jpg`, the strip, `preview_4x.png` on Umbra N3, `contact.png` (4x, Dusk baseline guide outside the sprite), `anim_4x.gif` at the `frame_ms` timings. Per entity `production/qa/evidence/art/<id>/contact_all.png` and `model_sheet_raw.jpg`. Line-ups `lineup_act1_{1x,4x}.png` and over the Act 1 far and mid layers `lineup_act1_on_bg_{1x,3x}.png`. Checks `production/qa/evidence/art/check_characters_round3.md`: 0 off-palette, 0 semi-transparent pixels, every canvas equals cell x frames, plus heights, onion-skin spreads and rim share.

## Generation record

- **Round 3: 3 generations of the 40 allowed**, all for the Cellar Archer (flow `Ay2WVHoMn4j9cDIiTjGq`, gpt-image-2.5-sunburst, `generations_count` 1): R3-1 model sheet (text to image, node `yOo2vZz299gxPcKnpOl7`), R3-2 tell and attack and R3-3 hurt and death (edits with `connect_from` R3-1). Log: `assets/art/_wip/a1_r3/gens_r3.log`. Every other entity reuses its round 2 generations (ids in the tables). No retries, no failures. No names of games, studios or artists in any prompt.

## Pipeline (reproducible): `assets/art/_wip/a1_r3/build_r3.py <id>` then `evidence_r3.py` and `manifest_r3.py`

1. `tools/asset-pipeline/matpix.py` runs on the round 2 raws with the round 2 sheet settings (`a1_r2/specs.py`), but with **marker ramps**: each material renders in unique intermediate colours, and the source's selective interior lines in a marker of their own (new optional `lock_colours` key; the CLI is unchanged). The material map is therefore exact.
2. `tools/asset-pipeline/volshade.py` (new) re-shades each material as a **top-lit volume**: a vertical run term (lit top, mid, shadow at the bottom of each run, smoothed across columns so no stair bands follow the outline) plus a Lambert term on a smoothed height field; quantised to the material's ramp from `a1_r3/cfg/<id>.json` (3 tones plus a highlight), clusters of 1 px merged, source lines kept, optional selective lines between materials, a fresh 1 px Ink outline, then the **rim**: 1 px (boss 2 px) inside the outline on up- and side-facing edges of the upper figure, in the act's rim colour, lone rim pixels dropped. CLI: `volshade.py shade CONFIG IN OUT --frames N`.
3. Per-entity hand fixes in code (`a1_r3/hooks.py`, `a1_r3/archer.py`): see each entity. Every idle is volume-locked: frames shifted so the torso centroid matches frame 0 (spreads in the check file).
4. Round 2 effects re-applied on final colours: Candle flash on windup frames 1 and 2 for every enemy (bible 4.3 asks for 2 frames), F3 glint frame, smears, orb.

## Scoring key

Own honest scores against Appendix A, criteria in order: P palette, S silhouette, T scale/technical, O outline, C cleanliness, L light/form, V value, St set consistency, A animation, Or originality. By my reading only the Newcomer clears 8.0; the Brute is closest of the enemies. The critics decide.
"""

out = [hdr]
for eid, title, score, parts, notes in E:
    sj = json.load(open(f"{REPO}/assets/art/sprites/{eid}/sprite.json"))
    out += [f"## {eid} ({title})", "", f"Score **{score}** ({parts}).", "",
            f"Cell {sj['cell'][0]} x {sj['cell'][1]}, anchor {sj['anchor']} (feet, bottom centre). Shading config `assets/art/_wip/a1_r3/cfg/{eid}.json`.", "",
            "| Animation | File | Frames | fps | frame_ms | Loop | Generation | Prompt (Change part) |",
            "|:-|:-|:-|:-|:-|:-|:-|:-|"]
    for k, a in sj["anims"].items():
        if eid == "cellar_archer":
            g, p = ARCHER[ARCHER_SHEET[k]]
        else:
            g, p = rows.get((eid, k), ("", ""))
        out.append(f"| {k} | `{a['file']}` | {a['frames']} | {a['fps']} | {a['frame_ms']} | {a['loop']} | {g} | {p} |")
    out += ["", notes, ""]

out += ["## Notes for code", "",
        "- Anchor = feet at bottom centre of every cell; art faces right. No cell, anchor or file name changed in round 3.",
        "- `SpriteLibrary` reads only `fps` and ignores `frame_ms`; per-frame durations need `frame_ms` (SpriteFrames `add_frame(anim, tex, duration)` with duration = frame_ms / average).",
        "- Every enemy's windup now flashes Candle on frames 1 and 2 (was frame 1 only); frame 4 is the F3 glint, hold it for the rest of the tell.",
        "- Cellar Archer: the bow's grip sits 22 px above the feet; the arrow should spawn at about (anchor x + 21, anchor y - 22) on attack frame 1, where the streak starts. The body is wider (hood and cape, about 32 px) than round 2's 19 to 23 px.",
        "- Barrel Brute attack frame 2 has a dust burst baked in at ground level in front; a runtime dust VFX would double it.",
        "- Cellar Warden walk is 10 % smaller than round 2 (matches the idle); a hurtbox sized from the old walk frames is too tall.",
        ""]
open(MAN, "w").write("\n".join(out))
print("wrote", MAN)
