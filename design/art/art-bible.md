# Art Bible: Last Orders

> **Status**: Draft (proposed by the art-director from Christian's direction; awaiting his review)
> **Owned By**: art-director
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Art Director Sign-Off (AD-ART-BIBLE)**: Not yet reviewed

Christian asked for "professional AAA graphics" in high-definition pixel art, side on, with an
immersive tavern. For a tiny team whose art comes from AI image generation, palette quantisation
and hand clean-up, "AAA" cannot mean pixel count or asset volume. It means **consistency, light,
animation and feedback**: every asset obeys the same palette, scale, outline and lighting rules, so
the game reads as one hand made it. This bible is written so that an independent critic can score
any asset against it (Appendix A) and a generator can be steered towards it (Appendix B).

Headings keep the template's spellings so tools can find them; the prose uses British English.

## 1. Visual Identity Statement

**The rule: firelight against the dark.** Every frame is a stage of crisp, hard-edged pixels lit
by warm light, and whatever the player must read right now (themselves, a threat, a die) is the
brightest, most outlined and most contrasted thing on screen. Everything else steps back into cool
shadow.

**Principle 1: Readable before beautiful** (serves Pillar 1, *Every hit lands*).
The gameplay layer (characters, platforms, projectiles, pickups) owns the full value range;
backgrounds are capped darker and less saturated (Section 4.5). Every enemy attack is preceded by
a white flash and a red tell (Section 4.3).
*Design test:* when adding detail and adding contrast are both options, add contrast. If a
background element is ever confused with a platform or a threat, darken or remove it.

**Principle 2: The dice are gilded** (serves Pillar 2, *The dice tell the story*).
Only d20 moments combine Gold `#F7A13B`, Spark `#FFE27A` and Candle `#F4EDE1` with a starburst.
No other effect, pickup or UI element may use that trio together, so a natural 20 is always the
most spectacular thing in the game.
*Design test:* when anything competes visually with a d20 result, the other thing dims or waits.

**Principle 3: Warm home, cold night** (serves Pillar 3, *Home between nights*, and Pillar 4).
The tavern is the warmest, most saturated, most crowded place in the game. The dungeon grows
colder with depth: Act 1 dim and earthy, Act 2 cold and teal, Act 3 cold and lavish. The
Newcomer carries a small warm light down with them, so the player is always the warmest figure in
the dungeon.
*Design test:* when a dungeon element could be warm or cold, make it cold unless it belongs to the
player, is loot, is a Hearth node, or is a Tale's deliberate intrusion (for example the Ember
Wedding's fire rooms).

## 2. Mood & Atmosphere

Each state has its own ambient tint (applied at runtime with a CanvasModulate or equivalent; these
tints are runtime values, not palette entries) and its own dominant palette group, so no two states
can be mistaken for each other in a single screenshot.

| State | Emotional target | Lighting character | Descriptors | Energy | Dominant colours | Ambient tint |
|:-|:-|:-|:-|:-|:-|:-|
| Tavern (Hollow Flagon) | Safety, belonging, gossip | Hearth and lantern key light, about 2000 K feel; medium contrast; soft pools of light, warm shadows never below Dusk | Crowded, golden, smoky, creaking, alive | Low to medium | Hearthlight ramp, Oak, Honey | `#E8D2B8` |
| Act 1: The Cellars | Uneasy curiosity, close walls | Sparse wall torches in warm pools; cool mauve darkness between; high contrast at torches | Damp, mouldy, cramped, dusty, forgotten | Medium | Cellar Mould ramp, Dusk, Ash, Oak | `#8E7F8C` |
| Act 2: The Drowned Cistern | Melancholy, awe, eerie song | Cold teal ambient, caustic ripples from water, bioluminescent wisps; no warm light except the player's | Echoing, vast, wet, mournful, glinting | Medium | Drowned Teal ramp, Deep, Slate, Frost | `#5E8A93` |
| Act 3: The Croupier's Vault | Seduction and menace | Overhead chandelier pools in gold over velvet dark; the most dramatic key-to-shadow ratio in the game | Lavish, gilded, hushed, rigged, hollow | Medium to high | Velvet ramp, Gold, Ink | `#8C6A86` |
| Combat (any act) | Focus, momentum | Act lighting plus 1-frame hit lights; telegraph flashes are the brightest non-player events | Snappy, punchy, readable | High | Act ramp plus Ember red tells and Candle flashes | Act tint |
| Boss arena | Dread, then defiance | A single strong key light on the boss from above; arena edges fall to Ink; boss title card | Monumental, theatrical, focused | Very high | Act ramp at its most saturated (steps 4 to 6) | Act tint darkened by 15% |
| Floor map (Ledger page) | Calm planning, anticipation | Even candle light on parchment, no hard shadows | Inked, handwritten, papery, quiet | Low | Straw, Honey, Tan, Soot ink | None (UI layer) |
| Event and Fortune Roll | Suspense before a roll | Spotlight narrows on the die; surroundings dim by 40% | Breath-held, candlelit, ritual | Rising | Bone die, Velvet (Ysolde's table), Gold | Current tint dimmed |
| Menus and title | Invitation | Exterior of the Flagon at night in rain; warm windows, cold street | Welcoming, rainy, lantern-lit | Low | Deep, Slate, Hearthlight windows | None |
| Death and return | Loss, then comfort | Death: colour drains to Ash and Pewter over 0.8 s while a ring of candle light closes to black. Return: the bar fades up in Hearthlight over 1.0 s as the bell rings | Hushed, tolling, then warm relief | Falls, then low | Ash, Pewter, then Hearthlight | Desaturated, then tavern |

## 3. Shape Language

**Silhouette philosophy.** Every character must be identifiable as a solid Ink silhouette at 1x
(game pixels) and at 50% size. Each archetype has exactly one dominant trait that survives the
silhouette test, listed below. Two characters that may share a room must never share a dominant
trait.

| Place or group | Shape family | Meaning |
|:-|:-|:-|
| Tavern | Rounds and sagging curves: barrels, arched beams, round tables, bellied tankards | Safety, comfort, age |
| Act 1 Cellars | Squat rectangles and low barrel vaults, rough broken edges | Weight, confinement |
| Act 2 Cistern | Tall arches, long verticals, S-curves, drips and ripples | Depth, flow, sorrow |
| Act 3 Vault | Sharp triangles, diamonds, perfect symmetry, polished edges | Calculation, chance, menace |
| The Newcomer (hero) | An upward "V": broad shoulders tapering to a planted stance, trailing scarf | Readiness, motion |
| Enemies | Hunched, forward-leaning, asymmetric; one oversized feature (club, maw, bow, sac) | Threat, intent |
| Patrons | Upright, rounded, vertical, each with one prop held near the body | Welcome, personality |
| UI | Rectangles with chamfered (cut) corners and brass studs; dice are the only hexagons | Craft, order |

**Dominant traits.**
Newcomer: amber scarf trailing behind. Cellar Grunt: oversized club, pear-shaped body. Rat Swarm:
low horizontal blobs in a pack. Cellar Archer: thin vertical body and tall bow. Mould Caster:
hooded triangle with glowing spore sacs. Barrel Brute: walking barrel torso. Drowned Thrall: long
dragging arms. Eel Lurker: S-curve rising from water. Choir Wisp: floating teardrop with an open
mouth. Siren Matron: flowing hair arcs wider than her body. Card Knight: paper-thin flat body that
turns edge-on. Dice Imp: cube body. Debt Collector: tall coat, tall hat, chained ledger. Mara Vell:
bar towel over shoulder. Old Tobin: stooped, with a stringed instrument. Brenna Coalhand: broad,
hammer on shoulder. Sister Ysolde: tall hood. Pip: small, carrying a tray.

**Hero versus supporting shapes.** The player and the current threat use the cleanest, largest
shapes and strongest contrast. Props and set dressing break their shapes into smaller clusters
and sit lower in value, so they read as texture rather than as figures (Gestalt figure and ground).

## 4. Color System

### 4.1 Master palette (32 colours)

All shipped art is quantised to this palette plus, where permitted, one accent ramp (4.2).
Each group is a ramp ordered dark to light and hue-shifted: shadows lean cool and purple,
highlights lean warm and yellow. IDs are used in specs and critic notes.

| ID | Hex | Name | Group and main use |
|:-|:-|:-|:-|
| N1 | `#0E0A12` | Ink | Neutrals: outer outlines, deepest shadow, foreground silhouettes |
| N2 | `#1C1622` | Soot | Neutrals: shadow, map ink, UI panel base |
| N3 | `#2E2536` | Umbra | Neutrals: stone shadow, cloth shadow |
| N4 | `#463B4F` | Dusk | Neutrals: stone mid shadow; background value cap |
| N5 | `#6A5E6E` | Ash | Neutrals: stone, iron, dead state |
| N6 | `#988C94` | Pewter | Neutrals: metal, fumble effects |
| N7 | `#CBBFB8` | Bone | Neutrals: bone, die body, cloth light |
| N8 | `#F4EDE1` | Candle | Neutrals: brightest highlight, hit flash, UI text |
| W1 | `#3A1F1A` | Char | Oak and skin: deep wood shadow, deep skin shadow |
| W2 | `#5C3324` | Dark oak | Oak and skin: wood, leather, dark skin |
| W3 | `#85502F` | Oak | Oak and skin: wood, leather, skin mid |
| W4 | `#B07444` | Tan | Oak and skin: skin, light wood |
| W5 | `#D9A066` | Honey | Oak and skin: skin light, rope, Newcomer's scarf, parchment shadow |
| W6 | `#F2CF8C` | Straw | Oak and skin: parchment, player rim light |
| F1 | `#4A1420` | Wine | Ember: deep red shadow, wine |
| F2 | `#7A1F2B` | Blood | Ember: player HP bar, blood (sparse) |
| F3 | `#B3322F` | Ember red | Ember: hostile tells, enemy eyes, enemy projectile rims |
| F4 | `#E0602F` | Flame | Ember: fire, Might stat, Embers currency |
| F5 | `#F7A13B` | Gold | Ember: gold coins, crit, elite rim |
| F6 | `#FFE27A` | Spark | Ember: crit spark, natural 20, flame cores |
| C1 | `#142033` | Deep | Stone and night: night sky, deep water |
| C2 | `#1F3550` | Slate | Stone and night: cold stone shadow |
| C3 | `#2F5470` | Steel | Stone and night: Newcomer's tunic, steel |
| C4 | `#4C7F94` | Damp | Stone and night: wet stone, steel light, mana bar |
| C5 | `#7FB3B8` | Frost | Stone and night: Frost Nova, Finesse stat, cold rim |
| C6 | `#C2E3DC` | Ice | Stone and night: ice, water glints |
| L1 | `#25381F` | Moss dark | Moss: moss shadow, bottle glass |
| L2 | `#4F6B2E` | Moss | Moss: moss, herbs |
| L3 | `#94B04A` | Lichen | Moss: healing, success ticks, poison (always shape-backed) |
| A1 | `#3D2459` | Arcane deep | Arcane: magic shadow |
| A2 | `#6B3F8C` | Arcane | Arcane: Blink, Wits stat |
| A3 | `#A574C9` | Arcane light | Arcane: spell highlights, mana sparkles |

### 4.2 Accent ramps (6 colours each)

| Ramp | Step 1 | Step 2 | Step 3 | Step 4 | Step 5 | Step 6 | Where allowed |
|:-|:-|:-|:-|:-|:-|:-|:-|
| H: Hearthlight | `#2A140F` | `#5E2A12` | `#A84A18` | `#E07B23` | `#FFB54D` | `#FFE8B0` | Tavern, patrons, portraits, UI, Hearth nodes, Ember Wedding rooms |
| M: Cellar Mould | `#1B1A10` | `#36341C` | `#5C5A2A` | `#8A8638` | `#B8B254` | `#DCD98E` | Act 1 environment and enemies |
| T: Drowned Teal | `#08181C` | `#0F3036` | `#175058` | `#23787A` | `#4FA9A0` | `#A6E0CC` | Act 2 environment and enemies |
| V: Velvet | `#1A0B1E` | `#3A1238` | `#631C55` | `#8E2C6E` | `#C04F8A` | `#F08CB4` | Act 3 environment and enemies; the Croupier; Ysolde (2 colours only, see 5.3) |

**Palette lock.** One asset uses the master 32 plus at most one accent ramp (38 colours maximum).
The Newcomer, weapons, pickups, shared VFX and the d20 use the master palette only so they read
the same in every act. Runtime lighting and tints may produce off-palette colours on screen; the
lock applies to source files. Palette files live in `assets/art/palettes/` (Section 8.5).

### 4.3 Semantic colours

| Meaning | Colour | Shape, motion or sound backup (colourblind safety) |
|:-|:-|:-|
| Enemy tell (attack coming) | Candle flash on the enemy for 2 frames, then Ember red F3 glint on the weapon | Wind-up pose held at least 300 ms; "!" glint shape; tell sound (audio-director) |
| Enemy projectile or hazard | Ember red F3 rim around any core colour | Spiky or jagged edge; ground telegraphs are rings or bars with tick marks |
| Player-owned effect | No red; Candle or Straw core | Round, smooth shapes |
| Critical hit / natural 20 | Gold F5, Spark F6, Candle N8 together | 8-ray starburst, 2x numerals, "CRIT" word |
| Fumble / natural 1 | Pewter N6, Ash N5 | Cracked die, dull puff, "FUMBLE" word |
| Heal / success | Lichen L3 | "+" glyph for heals, tick glyph for successes |
| Failure | Ember red F3 | Cross glyph and the word "FAIL" |
| Elite enemy | Gold F5 rim light pulsing at 1 Hz | Horned crest pip above its health bar |
| Interactable | Candle N8 1px outline when in range | Bobbing prompt glyph above |
| Stats | Might F4, Finesse C5, Wits A2, Charm W5 | Icons: fist, feather, eye, tankard |

Red and green never carry meaning alone: every semantic use above has a shape or word backup, so
the game is readable under deuteranopia, protanopia and tritanopia simulation.

### 4.4 Temperature per area

Tavern: warm key, warm shadows (shadows use W1, W2, H1, H2). Act 1: warm torch pools, cool mauve
shadows (N3, N4, M1). Act 2: cold key and cold shadows (C1, C2, T1, T2); the only warm pixels are
the player, loot and Hearth nodes. Act 3: gold key from chandeliers, cold velvet shadows (V1, V2,
N1). Boss arenas push their act's temperature to its extreme.

### 4.5 Value structure

The brightest pixel in any far or mid parallax layer may be no lighter than Dusk N4, except light
sources and windows. Near background layers cap at Ash N5. Gameplay-layer characters must include
at least one pixel of step 5 or 6 of a ramp (the rim) and their outline is always Ink N1, giving
a luminance contrast of at least 3:1 against the background directly behind them.

### 4.6 Lighting rules

1. **Baked key light from the top, slightly towards the camera.** Never from the left or right, so
   sprites flip horizontally without the light flipping. Shadows fall on undersides: under the
   chin, under arms, bottom of barrels.
2. **Material ramps.** Each material uses 3 tones plus 1 highlight, picked from one ramp in order.
   No pillow shading (shading that follows the outline inwards on all sides).
3. **Rim light on every character.** A 1px inner line along the top and outer edges of the
   silhouette (head, shoulders, outer arm, top of weapon). Colours: Newcomer Straw W6; Act 1
   enemies Bone N7; Act 2 enemies T6; Act 3 enemies V6; elites Gold F5; patrons H5; bosses the
   act colour 2px thick on the head and shoulders.
4. **Warm against cold.** Torches, hearths and lanterns are runtime 2D point lights tinted from the
   Hearthlight ramp; the cold ambient comes from the area tint (Section 2). The Newcomer carries a
   soft warm light of about 72 px radius at low energy in all dungeon acts.
5. **Smooth light, hard pixels.** Runtime lights may be soft gradients; baked sprite shading may
   not. No gradients, glows or soft shadows are painted into source files.
6. **Emissive pixels.** Eyes, spore sacs, wisps and flames may use step 5 or 6 colours in shadow
   areas; they are the only exception to the shadow-ramp order.
7. Glow (bloom) is permitted at low strength on light sources and emissive VFX only. Implementation
   belongs to the technical-artist.

## 5. Character Design Direction

### 5.1 Scale (game pixels at the 640 x 360 viewport, 16 px tiles)

| Group | Standing height | Frame canvas (w x h) | Anchor |
|:-|:-|:-|:-|
| The Newcomer | 48 px (3 tiles) | 128 x 80 | Feet at bottom centre (64, 80) |
| Grunts (Cellar Grunt 40, Cellar Archer 44, Mould Caster 46, Drowned Thrall 46, Card Knight 52) | 40 to 52 px | 96 x 80 | Bottom centre |
| Small foes (Rat 10, Choir Wisp 20, Dice Imp 24, Eel Lurker head 24 above water, 96 long) | 10 to 24 px | 32 x 32 to 128 x 48 | Bottom centre; wisps centre |
| Elites (Barrel Brute 72, Siren Matron 80, Debt Collector 76) | 64 to 80 px | 160 x 112 | Bottom centre |
| Bosses (Rat King 128, Cellar Warden 144, Drowned Choirmaster 176, Croupier's Champion 160, The Croupier 192) | 128 to 192 px | 320 x 224 (Croupier 384 x 256) | Bottom centre |
| Patrons (Pip 36, Tobin 46, Mara 50, Ysolde 54, Brenna 54) | 36 to 54 px | 96 x 80 | Bottom centre |
| Dialogue portraits | Head and shoulders | 96 x 96 | Eyes on row 36 to 40 |

These sizes double the feel prototype's 12 x 24 px hurtbox. The game-designer and gameplay
programmer must rescale hurtboxes, attack boxes, jump and run values to match (flagged, not
decided here). The brief's guide of 48 to 64 px is met at its low end, which keeps rooms readable
at 640 x 360 (the screen is 7.5 Newcomer heights tall).

### 5.2 The Newcomer

A nobody with a borrowed sword: androgynous build, short cropped dark hair, Steel C3 tunic with
Damp C4 lights, Dark oak W2 leather belt and boots, an amber Honey W5 scarf whose tails trail one
to three frames behind every motion (secondary animation that shows direction and speed). The
borrowed Shortsword is plain steel with a cloth-wrapped grip. Gear does not change the body sprite;
weapons do (5.5). The face shows two eye pixels and a one-pixel brow line; expression comes from
pose. The portrait carries the facial detail.

### 5.3 Telling groups apart at a glance

- **Enemies:** 1 to 2 px emissive eyes or core in Ember red F3; hunched, forward lean; act rim light.
- **Patrons:** no glowing eyes, upright and rounded, Hearthlight rim. Sister Ysolde alone wears two
  Velvet colours (V3, V4) on her hood lining, a deliberate hint of the Croupier.
- **Player:** the only Steel-and-Honey figure, the only Straw rim, carries the warm light.
- **Elites:** pulsing Gold rim and a crest pip. **Bosses:** at least 2.5 times the Newcomer's height.

Patron briefs: Mara Vell (sleeves rolled, apron, keys at belt, dark braid, a gold ring on her right
hand). Old Tobin (patched long coat, scarf wound high round his throat, a lute-like stringed
instrument). Brenna Coalhand (sleeveless, leather apron, soot smudges, cropped hair, hammer).
Sister Ysolde (tall hood, dice on a cord, face half-shadowed). Pip (oversized apron, tray, cap,
eyes that catch the light).

### 5.4 Pose, expression and detail economy

Poses push a clear line of action; anticipation frames exaggerate by 2 to 4 px; every melee swing
has exactly one smear frame. At 48 px a face is 6 to 8 px, so detail goes into silhouette and
colour blocks: minimum cluster 2 px, no single-pixel noise, at most 4 materials per figure.
Portraits (96 x 96, master palette plus Hearthlight) have 4 expressions per character (neutral,
warm, troubled, sharp), a 2-frame blink and a 3-frame mouth overlay for speech.

### 5.5 Animation frames and timing

Timings are per frame in milliseconds and match the prototype's startup, active and recovery
windows; if gameplay retunes those windows, the frame durations change with them.

| Action | Frames | Per-frame timing (ms) | Total | Notes |
|:-|:-|:-|:-|:-|
| Idle | 6 | 150 each | 900 loop | Breathing, scarf drift |
| Run | 8 | 80 each | 640 loop | Two strides per cycle; feet must not slide at 150 px/s |
| Jump | 8 | Rise 2 x 60 (loop last), apex 2 x 80, fall 2 x 80 (loop), land 2 x 50 | Held | Double jump adds a 4-frame tuck at 60 |
| Air dash | 3 | 40, 50, 50 | 140 | Afterimage VFX separate |
| Attack 1 | 4 | 50 anticipation, 80 smear (active), 80, 80 | 290 | Shortsword timing |
| Attack 2 | 4 | 50, 80 smear, 80, 80 | 290 | Opposite arc to Attack 1 |
| Attack 3 | 5 | 80, 100 smear, 90, 90, 80 | 440 | Lunge; biggest arc of the combo |
| Heavy | 8 | 90, 90, 80 (startup), 60, 60 (active), 120, 110, 110 | 720 | Weapon flashes Candle on frame 3 |
| Roll | 6 | 50, 45, 45, 45, 45, 50 | 280 | Frames 2 to 5 read as a tight ball |
| Hurt | 3 | 50 (Candle flash), 100, 100 | 250 | Knocked back pose |
| Death | 10 | 100 each, last held | 1000 | Ends kneeling, then slump |

Weapon sets: Shortsword uses the table above. Twin Daggers have 5 light attacks of 3 frames each
(40, 60 smear, 70). Warhammer, Spear and Oak Staff keep 3 light attacks plus heavy, with frame
counts set to each weapon's tuned windows. Locomotion sheets are drawn without the weapon and carry
a per-frame hand anchor; attack sheets are drawn with the weapon baked in.

Enemy baseline: idle 4 to 6 frames at 150 ms, walk 6 at 100 ms, tell 3 to 4 frames held for at
least 300 ms in total, attack 3 to 5 at 60 to 80 ms, hurt 2 at 80 ms, death 6 to 8 at 80 ms.
Bosses: idle 8 at 120 ms, every special move has its own tell of at least 500 ms. Patrons: idle 8
to 12 at 150 to 180 ms, talk 4 at 120 ms, one signature gesture of 6 to 10 frames.

## 6. Environment Design Language

**Architecture.** The Hollow Flagon is a timber-framed coaching inn on stone footings: low beams,
an inglenook hearth, a long bar, round tables, a dice alcove, a notice board and the cellar door.
The Cellars are brick barrel vaults, wine racks, cask stacks and older foundations underneath. The
Cistern is a drowned antique waterworks: columns, sluice gates, a choir loft half under water. The
Vault is a counting house turned gaming hall: card tables, chip towers, gilded doors and a great
wheel of chance.

**Texture philosophy.** Hand-cleaned pixel art, not painted and not 3D-rendered. Surfaces read
through clusters of 2 px or more and a few deliberate cracks or highlights per tile. Dithering is
limited to 2 x 2 ordered checker patterns on large background surfaces (sky, fog, far walls); never
on characters, tiles on the gameplay layer, or UI.

**Tiles.** 16 x 16 px. Solid ground and platforms have a 2px lit top lip (step 5 or 6 of the area
ramp) so collision surfaces always read. One-way platforms are 6 px thick planks with the same lip.
Background walls never use a lip. Each biome tileset provides a 47-tile terrain set plus 8 variants.

**Prop density per 640 px screen.** Tavern: 20 to 30 props (it should feel crowded and lived in).
Combat rooms: at most 6 props on the gameplay layer, none of which may look solid if it is not.
Boss arenas: at most 3 gameplay-layer props.

**Environmental storytelling.** Each Tale adds dressing to its rooms (Ember Wedding: ribbons and
scorched garlands; Rat Court: tiny crowns and gnawed thrones). Story flags can change the tavern
(a new verse pinned up when Tobin regains a line; a smith's mark in the cellar wall hinting at
Brenna's brother; tally marks by the cellar door that grow with runs started).

**Parallax layers** (scroll factor relative to the camera; 1.0 is the gameplay layer).

| Biome | Far | Mid | Near background | Gameplay (1.0) | Foreground |
|:-|:-|:-|:-|:-|:-|
| Tavern | Night road and rain seen through windows (0.15) | none | Back wall, shelves, hearth (1.0, drawn darker) | Floor, bar, tables, patrons | Beams, hanging lanterns, chair-back silhouettes (1.25) |
| Act 1 Cellars | Black depth with faint arches and distant lantern specks (0.1) | Brick vaults, wine racks (0.35) | Cask stacks, pipes, mouldy brick (0.7) | Tiles, platforms | Chains, cobwebs, cask silhouettes in Ink (1.3) |
| Act 2 Cistern | Flooded colonnade fading into teal fog (0.1) | Columns, sluice gates, falling water (0.3) | Dripping pipes, choir balconies (0.65) | Tiles, water surface | Hanging weed, drips (1.3) |
| Act 3 Vault | Receding coin hoards and vault doors (0.1) | Slowly turning wheel of chance, velvet curtains (0.35) | Card tables, chip towers, chandeliers (0.7) | Tiles, platforms | Rope stanchions, coin and card silhouettes (1.3) |
| Boss arenas | One painted backdrop (0.1) | One set-piece layer (0.4) | none | Arena | At most one edge silhouette |

Foreground elements are Ink N1 or N2 silhouettes, cover at most 15% of the screen and never hide
the player for longer than 0.3 s. Far layers tile seamlessly at 640 px wide; mid and near layers
at 1280 px.

**Ambient VFX.** Torch flames 6 frames at 100 ms, hearth 8 frames at 100 ms, drips and dust motes
as 1 x 1 or 2 x 2 px palette particles. No particle may be scaled to a non-integer size.

## 7. UI/HUD Visual Direction

**Approach.** Screen-space HUD with diegetic materials: oak panels, brass studs, parchment and bone
dice. The floor map is a page of Tobin's Ledger drawn in ink; the pause menu is the Ledger itself.
Layout, flow and input belong to the ux-designer; this section governs the look.

**Panels.** 9-slice oak panel, 24 x 24 source with 8 px margins: outer 1px Ink, 1px Dark oak,
fill Soot, 1px Honey inner highlight on the top and left edges, 3 x 3 brass studs (Gold F5 with a
Spark pixel) at the corners, chamfered corners. Parchment panel (Straw fill, Honey and Tan edges,
torn 2 px edge) for the map, Ledger and events. Buttons have 3 states: normal, hover (Candle
outline), pressed (shifted down 1 px).

**Typography.**

| Use | Font | Licence | Size |
|:-|:-|:-|:-|
| Titles, boss names, act cards (4 words or fewer) | Jacquard 12 (pixel blackletter, Google Fonts) | SIL Open Font License 1.1 | 12 px or 24 px only |
| Body, dialogue, tooltips, numbers in UI | monogram (by datagoblin, itch.io) | CC0 (public domain dedication) | Native size and integer multiples only |
| Damage numbers and die faces | Custom bitmap numerals, 5 x 7 px (2x for crits) with Ink outline | Ours | 1x or 2x |

Store each licence file next to the font in `assets/art/ui/fonts/` and recheck it at download time.
Fallback if either licence changes: Pixelify Sans (SIL OFL 1.1). Text is Candle N8 on dark panels or
Soot N2 on parchment. Minimum readable size: monogram at native size; nothing smaller ships.

**Art versus readability decision.** Blackletter suits the tavern but is hard to read, so it is
restricted to short titles at 12 px or larger; all numbers, rules text and modifiers use monogram.
Dark moody rooms versus readable fights is resolved by the value cap in 4.5.

**HUD visuals.** HP bar Blood F2 over Wine F1 in an oak frame (about 96 x 8 px); mana Damp C4
(80 x 6 px); XP a 2 px Honey line; Gold as a coin icon, Embers as a Flame ember icon, Luck tokens as
up to 3 small horseshoes. Icons 16 x 16 on 20 x 20 slots, 3/4 view, 1px Ink outline, at most 8
colours each. Relic rarity is shown by frame colour and shape: Common plain iron (Pewter, square
corners), Uncommon steel (Frost, notched corners), Rare gilded (Gold, ornate corners with a gem).

**Floor map icons** (16 x 16, Soot ink with one colour accent): Fight crossed blades, Elite horned
helm, Event a die with a question mark, Merchant coin purse, Hearth a flame in an arch, Treasure a
chest, Boss a 32 x 32 act emblem. Paths are dotted ink lines; the current position is a candle stub.

**The d20.** Face-on icosahedron: hexagonal outer silhouette, point up, one central triangular face
bearing the numeral and six surrounding facets in 3 tones, 1px Ink outline. Sizes: 16 x 16 (swing
roll near the player), 32 x 32 (crits, fumbles, HUD), 64 x 64 (Fortune Roll and event checks).
Materials: swing and check dice are Bone (N6, N7, N8) with Soot numerals; Ysolde's Fortune die is
Velvet (V2 to V4) with Gold numerals. Natural 20: die turns Gold and Spark with a Candle glint;
natural 1: Pewter and Ash with a crack across the face. Every roll shows its modifiers as small oak
tags beside the die, each with its stat icon and a signed value (for example "+2" with the fist).

**UI motion.** Snappy and physical: panels swing in like hanging signs in 120 to 160 ms with a 1 px
overshoot; the d20 tumbles 8 frames at 50 ms, lands with a 2-frame squash, then reveals its numeral
with a 1-frame Candle flash. No easing or scaling that produces non-integer pixel sizes.

**Feedback VFX.** All VFX are hand-cleaned frame sprites at 1x, master palette, 40 to 60 ms frames,
at most 4 colours plus Candle.

| Effect | Size | Frames | Look |
|:-|:-|:-|:-|
| Hit spark | 32 x 32 | 5 at 40 ms | Angular triangle shards aligned to the hit direction, Candle core, Straw edge |
| Critical hit | 48 x 48 | 1 full-silhouette Candle flash on the target, then 7 at 40 ms | 8-ray starburst in Gold, Spark and Candle; 2x numerals in Spark rise 12 px over 400 ms |
| Normal damage number | 5 x 7 digits | Rises 8 px over 300 ms | Candle with Ink outline |
| Fumble | 24 x 24 | 4 at 60 ms | Dull Pewter puff, small Pewter digits, the word "FUMBLE" |
| Damage to player | 5 x 7 digits | Rises 8 px | Ember red with Ink outline |
| Firebolt | 16 x 10 projectile | 4-frame loop at 60 ms plus trail | Spark core, Flame body, round head (no red rim: it is the player's) |
| Frost Nova | 96 px radius ring | 8 at 50 ms | Ice core, Frost and Damp crystals |
| Ward | 40 x 56 shell | 6-frame loop at 80 ms | Honey and Straw hexagonal shimmer |
| Blink | 48 x 48 | 6 out, 6 in at 40 ms | Arcane implosion, afterimage in A2 |
| Enemy death | 48 x 48 | 6 at 60 ms | Dust burst in the act ramp, coins and embers pop out |

Forbidden screen effects: chromatic aberration, film grain and full-screen blur (they break the
pixel grid). A CRT filter may exist only as an off-by-default option.

## 8. Asset Standards

### 8.1 Resolution and engine settings

Native viewport 640 x 360, integer scaled (3x at 1920 x 1080). Texture filter nearest, mipmaps
off, 2D transforms and vertices snapped to pixels. Every asset is authored at 1:1 game pixels:
no runtime rotation of sprites except in 90 degree steps, no non-integer scaling, no mixed pixel
sizes. Godot settings and import presets are owned by the technical-artist.

### 8.2 Pixel rules

- **Outlines.** Characters, enemies, pickups and icons: 1px Ink N1 outer outline. Interior lines use
  the darkest tone of the local material (selective outline), never Ink. Gameplay tiles: no outer
  Ink outline; edges use the darkest tone of the ramp, with the lit top lip. Parallax layers: no
  outlines. UI: 1px Ink outer plus 1px inner highlight. Interactables in range gain a 1px Candle
  outline outside the Ink one.
- **Clean lines.** Curves step in consistent runs (1, 2, 3 or 3, 2, 1); no doubled outline corners;
  no orphan pixels; no banding (parallel stair-step shading lines).
- **Alpha.** Fully opaque or fully transparent only (0 or 255). Translucency comes from runtime
  modulation, never from source pixels.

### 8.3 Formats and budgets

| Item | Rule |
|:-|:-|
| Format | PNG, RGBA 8-bit, sRGB, no colour profile embedded beyond sRGB |
| Animation | Horizontal strips, equal frames, no padding; frame durations from 5.5 go into Godot SpriteFrames |
| Atlas size | 2048 x 2048 maximum per texture (browser safety) |
| Memory target | Up to 96 MB of art textures resident per act (to be confirmed by the technical-artist) |
| Poly budgets, LODs, material slots | Not applicable (2D sprites); one LOD: the 1x sprite |

Art preference versus technical limit: larger 64 px heroes would carry more detail, but would
shrink the playfield and grow memory; the 48 px choice was made for readability and budget.

### 8.4 Naming

`[category]_[name]_[variant]_[size].[ext]`, all lowercase; multi-word fields use hyphens.
Categories: `char`, `enemy`, `boss`, `patron`, `portrait`, `tile`, `prop`, `bg`, `ui`, `icon`,
`vfx`, `pal`. The size field is `stripNN` (frame count) for animations, `WxH` for still images,
or the tile size for tilesets.

Examples: `char_newcomer_shortsword-attack1_strip04.png`, `enemy_cellar-grunt_tell_strip04.png`,
`boss_rat-king_idle_strip08.png`, `patron_mara-vell_idle_strip10.png`,
`portrait_brenna-coalhand_troubled_96x96.png`, `tile_cellars_ground_16.png`,
`bg_cistern_far_640x360.png`, `ui_btn-primary_hover_48x16.png`, `icon_relic-lucky-horseshoe_rare_16x16.png`,
`vfx_hit-spark_crit_strip07.png`, `pal_act1-cellars_38.png`.

### 8.5 Folders

```
assets/art/
  palettes/          master and per-area palettes (.png swatch, .gpl, .hex)
  characters/newcomer/
  patrons/           one subfolder per patron
  portraits/
  enemies/act1-cellars/  enemies/act2-cistern/  enemies/act3-vault/
  bosses/
  environments/tavern/  environments/act1-cellars/  (tiles/, props/, bg/ in each)
  ui/frames/  ui/icons/  ui/dice/  ui/fonts/
  vfx/
  _wip/              raw generations and clean-up files; contains a .gdignore, never shipped
```

### 8.6 Production pipeline

1. Generate on a flat magenta `#FF00FF` background (Appendix B).
2. Detect the fake pixel grid and downscale with nearest neighbour to the target size in 5.1.
3. Quantise to the permitted palette without dithering; key out magenta; binarise alpha.
4. Hand clean-up in Aseprite, LibreSprite or Pixelorama: outline pass, orphan removal, rim light,
   anchor alignment, frame-to-frame consistency.
5. Automated checks (built by the technical-artist): palette, canvas size, alpha, naming.
6. Composite over the area background at 1x and 4x; critics score it (Appendix A).

## 9. Reference Direction

These are for human readers. Never put game titles, studio names or living artists' names into
generation prompts (Appendix B).

| Reference | Take | Avoid |
|:-|:-|:-|
| Blasphemous (pixel art game) | Proof that 640 x 360 with about 50 to 60 px figures supports dramatic, detailed side-on art; strong chiaroscuro | Its religious iconography, grotesque body horror and red-and-gold sacred palette |
| Dead Cells (pixel art game) | Fluid combat animation, one-frame smears, punchy hit feedback, readable enemies in busy rooms | Its rendered-3D-to-pixel look and neon saturation |
| Hades (hub structure only) | A warm home whose cast reacts to your deaths; distinct look for home versus the descent | Its painted comic style, characters, mythology and any of its art |
| Dutch Golden Age tavern paintings (Adriaen van Ostade, Jan Steen; public domain) | Crowded, warm, smoky interiors; patrons as characters; brown and amber harmonies | Muddy low-contrast values; we keep hard pixel clarity |
| Candlelit night scenes of Georges de La Tour (public domain) | A single warm source carving faces out of darkness; for portraits and the dice table | Over-darkness that hides gameplay |

## Appendix A: Scoring Rubric

Critics receive each asset at 1x and at 4x (nearest neighbour), composited over its area
background, with the automated check report and its row from Section 5.1 or 8. Each criterion is
scored 0 to 10. Criterion 9 applies only to animated assets; for still assets the overall score is
the mean of the other nine.

**Ship rule:** an asset ships only at an **overall score of 8.0 or better** from every critic, with
no single criterion below 6 and the automated palette check passed. Anything lower returns to
clean-up with the critic's notes.

| # | Criterion | 6 looks like | 8 looks like | 10 looks like |
|:-|:-|:-|:-|:-|
| 1 | Palette discipline | Every pixel in the permitted palette, but ramps used out of order or one ramp doing every job | Correct ramps per material, hue-shifted shadows, no more than one accent ramp | Colour choices that strengthen meaning: semantic colours exactly as in 4.3, rims in the right group, nothing wasted |
| 2 | Silhouette and readability | Identifiable as a black silhouette at 1x, but the dominant trait is weak | Dominant trait from Section 3 obvious at 1x and at 50% | Identifiable and its action or state obvious from the silhouette alone in every frame |
| 3 | Scale, grid and technical fit | Height within 4 px of spec; correct canvas; one or two mixels or soft pixels | Exact height, canvas, anchor and naming; binary alpha; no mixels | As 8, and it sits perfectly on 16 px tiles beside sibling assets with no adjustment |
| 4 | Outline and line quality | Ink outline present with a few jaggies or doubled corners | Clean outline, selective interior lines, consistent curve steps | Lines that describe form and motion; no correction possible |
| 5 | Pixel cleanliness | A few orphan pixels or AI artefacts (melted hands, stray marks) remain but are minor | No orphans, no noise, clusters 2 px or larger, no banding, no AI artefacts | Every cluster deliberate; reads as hand-made by a senior pixel artist |
| 6 | Light, form and material | Top key light mostly consistent; some pillow shading; rim incomplete | Consistent top key, 3 tones plus highlight per material, full rim per 4.6 | Materials (wood, steel, cloth, skin, stone) clearly different and believable in 4 tones |
| 7 | Value hierarchy in context | Readable over its background but competes with it | Meets 4.5: gameplay assets pop at 3:1 or better; backgrounds sit under the caps | The eye goes exactly where it should first, in a busy in-game composite |
| 8 | Style and set consistency | Recognisably the same game, but proportions or detail level drift from siblings | Matches bible proportions, shape language and siblings in the same set | Indistinguishable in hand from the best existing approved assets |
| 9 | Animation (animated assets) | Frame counts and timings within 20% of 5.5; minor boiling or volume drift | Exact counts and timings, clear anticipation and smear, no boiling, feet planted | Weight, follow-through (scarf, hair, cloth) and appeal; the tell is unmissable |
| 10 | Originality and world fit | Fits the mood but generic | Clearly belongs to its area and Tale, and matches the mood row in Section 2 | Adds story (a detail that hints at a character or Tale); nothing resembles any existing IP |

Any resemblance to a published game's character, monster or logo, or any text, watermark or
signature in the asset, scores criterion 10 as 0 and fails the asset regardless of the overall.

## Appendix B: Prompt-Writing Guide

**Prompt structure (always in this order).**
1. **Style block (verbatim every time):** "2D side-scroller pixel art sprite, strict side view,
   orthographic, hard-edged square pixels, limited palette, 1-pixel dark outline, flat cel shading
   with 3 tones per material, light from directly above, thin warm rim light, flat solid magenta
   background, no ground shadow, full body centred."
2. **Subject block (verbatim per character, saved in `assets/art/_wip/prompts/`):** for example
   "young adventurer, androgynous, short cropped dark hair, steel blue tunic, brown leather belt
   and boots, long amber scarf, plain short sword with cloth grip."
3. **Pose or action:** one pose per image, for example "mid-swing, sword arm extended forwards,
   facing right."
4. **Area mood words** from Section 2 for environments only.

**Negative terms:** blurry, anti-aliasing, gradient, soft shading, airbrush, glow, 3D render,
photo, painterly, isometric, perspective, front view, text, letters, numbers, watermark,
signature, logo, frame, border, drop shadow, dithering noise, JPEG artefacts, extra limbs, extra
fingers, multiple characters, cropped, cut off.

**Never in a prompt:** names of games, studios, film franchises, living artists, or any published
tabletop game's monsters, spells or settings.

**Background removal.** Always generate on flat magenta `#FF00FF` (not in our palette). Key it
out after quantising, then set every pixel to alpha 0 or 255. Never trust a generator's own
"transparent background" output; it leaves soft halos.

**Keeping a character consistent across frames.**
1. Make an approved model sheet first: side view at 1x, colours already quantised, scored 8+.
2. Feed the model sheet as the reference image for every later generation, and reuse the same
   subject block and, where the tool allows, the same seed.
3. Generate key poses only (contact, anticipation, smear, recovery), ideally several in one image
   as "a row of 4 frames of the same character" so the generator keeps them consistent.
4. Build in-betweens by hand from the key poses: copy the head and torso from the model sheet,
   redraw limbs and the scarf.
5. Check volume by onion-skinning: head size and torso length must not change by more than 1 px
   between frames.
6. Environments: generate one tile or prop per image at 8x target size, then downscale.
   Backgrounds: generate wide, downscale, then apply the value caps in 4.5 by hand.

## Open Questions

- The Newcomer's look (androgynous, scarf, steel tunic) is a proposal for Christian to confirm.
- Hurtbox and movement values must scale to the 48 px Newcomer (game-designer and gameplay
  programmer).
- The technical-artist to confirm the 96 MB per-act texture target, glow settings and the
  automated palette check.
- Font licences to be rechecked at download and stored with the files.
