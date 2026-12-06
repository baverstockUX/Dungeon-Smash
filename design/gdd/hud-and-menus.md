# HUD and Menus

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: The dice tell the story (every roll shows its modifiers); Every hit lands (the player always knows what happened)

## Summary

Everything the player reads: the in-run HUD, d20 pop-ups, the boss bar, the run map, perk, event and merchant screens, pause and settings, title, end-of-night summary, and the tavern's prompts and dialogue box. It sets readability rules for a 640x360 viewport, 44 CSS px touch targets and colour-blind safe signalling.

> **Quick reference**: Layer: `Presentation` · Priority: `MVP` · Key deps: `Input and Controls, Game Data, d20 Resolution, Combat, Progression, Run Map, Events, Run Economy, Tavern Hub, Dialogue, Save and Settings`

## Overview

The HUD stays in the corners during fights, so the centre of the 640x360 view belongs to combat. Information that needs a decision (perks, events, the map, the merchant) gets its own screen and pauses the game. Every d20 result is shown with its parts (roll, each modifier, total, DC, verdict), because a roll the player cannot read feels like the game cheating. All layouts are specified in viewport pixels at UI scale 1.0 and adapt per screen: text grows on small phones and touch targets never drop below 44 CSS px. Colour is never the only signal.

## Player Fantasy

A glance tells me how hurt I am, how much mana I have and how close the next level is. When the die lands, I see why I passed or failed, and I feel I earned it or was unlucky in a fair way. Menus are quick, the tavern prompts are clear, and nothing makes me squint on my phone.

## Detailed Design

### Core Rules

**1. Readability rules (all screens).**
- Text roles at text size 100%, in viewport px (the 640x360 base): Micro 11 (captions, odds, status strips, save pop-ups), Body 13 (descriptions, dialogue, menu items, damage numbers), Heading 18 (screen and panel headings, speaker plates, crit numbers), Title 28 (title and results banners), HUD 12 (counters and prompts over the game world, tabular figures). Nothing smaller than 10 px is ever drawn. The project stretches with `canvas_items`, so text is rasterised at the screen's own resolution: Body is 39 px on a 1080p screen and about 14 CSS px on an 844x390 phone.
- Every role size comes from `UiThemeBuilder` (theme type variations, `role_size()` or `live_role_size()` for text built in code), never a literal, so the Text size setting (100%, 125%, 150%) reaches every screen.
- Text drawn over the game world (HUD, prompts, room banners, damage numbers, save pop-ups, telegraph words) has an Ink outline (`WORLD_OUTLINE`, 3 px, thicker on damage numbers) and a soft drop shadow. Panel text needs contrast of at least 4.5:1 against its panel (`UiPalette.readable_on()` and `semantic_text()` nudge a colour along its own ramp until it passes), bar fills at least 3:1 against their backing.
- UI scale setting: 100%, 125%, 150%. On touch devices the default is the smallest step that keeps Body text at 12 CSS px or more (Formula 1). Every screen must fit at 150% without clipping; panels wrap text and lists scroll.
- Touch targets: when the device class is Touch, every tappable element is at least `ceil(44 / S)` viewport px in both dimensions (Formula 2). Mouse and pad layouts may be denser.
- No screen-wide flash happens more than 3 times per second. "Reduce flashing" swaps flashes for outlines.

**2. Colour-blind safe signalling.** Each state pair differs by shape, text or position as well as colour.

| Signal | Colour | Non-colour cue |
|-|-|-|
| Health / mana | red / blue | heart / droplet icon, separate rows, bar heights 10 and 6 px |
| Critical / fumble | gold / grey | "CRIT" / "FUMBLE" word, burst shape / cracked die icon |
| Check success / failure | green / red | "SUCCESS" with tick icon / "FAIL" with cross icon |
| Relic rarity | grey, green, blue, gold | rarity word on every card; border with 0, 1, 2 notches, boss relics a crown |
| Map nodes | per type | unique icon silhouette per type, name in the focus tooltip |
| Reachable / unreachable node | bright / dim | outline ring and pulse / no ring, 50% opacity |
| Can / cannot afford | normal / red price | lock icon and "Not enough gold" |
| Low health | red pulse | cracked heart icon, heartbeat sound |
| Damage dealt / taken | white or gold / red | above enemy / above player with a minus sign |

Palettes must also pass a deuteranopia, protanopia and tritanopia simulation (art-director owns the actual colours).

**3. In-run HUD layout** (viewport px, scale 1.0).

| Element | Position and size | Behaviour |
|-|-|-|
| Health | heart 12x12 at (6, 6); bar 120x10 at (20, 7); "84/110" Micro at (144, 6) | Damage leaves a pale "chip" segment that drains after 0.4 s. Below 25% the heart cracks and the bar pulses at 1 Hz |
| Mana | droplet at (6, 20); bar 120x6 at (20, 23); value at (144, 19) | A tick mark on the bar shows the equipped spell's cost |
| Level and XP | "Lv 3" Micro at (6, 32); bar 100x3 at (40, 36) | On level up the bar flashes once and "LEVEL UP" appears over the player |
| Slots | weapon, spell, item, 20x20 each at x = 6, 30, 54, y = 44 | Spell slot hatched and dimmed when mana is short; input glyph under the spell and item slots (not on touch) |
| Gold, Embers, Luck | right-aligned at x_r (Formula 3), y = 6 | Coin and ember icons with numbers; Luck as 3 clover pips, filled or hollow |
| Relic strip | right-aligned at x_r, y = 22, 16x16 icons, 2 px gap | Up to 10 icons then "+N". A new relic pulses 2 s. Full list in Pause > Build |
| Wave | "Wave 2/3" Micro, top-centre (320, 6) | Hidden outside Fight and Elite rooms |
| Banner | centre band y = 120 to 180, Heading with outline | "Room cleared", "Wave 2" (prototype announce style), 1.2 s |
| Boss bar | name Body centred at y = 330; bar 300x8 at (170, 344) | Notches mark phase thresholds; chip drain as health. Only in Boss rooms |
| Interact prompt | world space, 8 px above the interactable | glyph plus verb, for example "[E] Open" |

**4. d20 pop-ups.** Three sizes, by how much the roll matters.
- **Attack rolls** (every swing): no pop-up unless something happened. Critical: "NAT 20! CRIT" or "CRIT 19" (crit range shown, for example "19-20"), gold, burst. Fumble: "FUMBLE", grey, cracked die. Floating text above the target, 0.8 s (prototype). Setting "Show every attack roll" adds a small number on each hit.
- **Saving throws** (in combat, no pause): a 1.2 s card above the player: die icon, "SAVE 13 + Wits 2 = 15 vs 12: HALVED" or "FAILED".
- **Skill checks** (events, dialogue, Fortune Roll): a centre panel, game paused. The die tumbles 0.8 s, lands, then each modifier slides in 0.15 s apart: "14 + Charm 2 + Silver Tongue 1 = 17", then "DC 16 (Hard)" and the verdict word. Natural 20 and natural 1 show "NATURAL 20" or "NATURAL 1" whatever the modifiers. Accept skips straight to the result. If the check failed, the player has Luck and the check allows rerolls (`d20-resolution.md`), the panel offers "Spend a Luck token to reroll? (Luck 2/3)" with "Keep result" focused by default.

**5. Run map screen.** Opens after each node and from the `map` action (read-only, game paused). Header 24 px: act name, HP, gold, Luck. Rows run bottom (row 1) to top (boss) at the y values in Formula 4; nodes in a row are centred with 100 to 120 px spacing (positions from `run-map.md`). Node icons 24x24 with a 32 px focus ring. Taken path: solid line; possible paths: dotted; reachable nodes pulse. Focus moves only between reachable nodes; a tooltip at the bottom names the node and its reward type. Accept travels. On touch, the first tap focuses and shows the tooltip, a second tap on the same node or the "Go" button travels; only reachable nodes take taps, so overlapping hit areas of other rows never matter.

**6. Level-up perk choice.** Pauses the game; header "Level 4! Choose a perk". Three cards 184x236 at x = 28, 228, 428, y = 72: icon 32x32, name (Heading), tag line (Micro), description (Body, up to 6 lines), "Owned 1/3" for stacking perks. Left and right move focus; accept takes the focused card. Input lock per `input-and-controls.md` (0.4 s). Touch: tap to focus, tap again or "Take" to confirm.

**7. Event screen.** Art 200x150 at (16, 40); title Heading above; text Body in a panel x = 232 to 624; options listed below the text. An option with a check shows a badge and the odds: "[Charm, DC 12] Talk him down (need 10+, 55%)" (Formula 5). Options the player cannot take stay visible, dimmed, with the reason: "Requires 30 gold". Results show in the same panel with the effects listed ("+1 Luck", "-12 HP").

**8. Merchant screen.** Gold at top right. Stock as 64x72 tiles in a 4x2 grid on the left; a detail panel on the right shows name, description and price. If Charm changes the price, the old price is struck through beside the new one ("60 54"). Accept on a tile focuses the panel's "Buy" button; a second accept buys. Unaffordable stock stays focusable for reading, shows the lock icon and "Not enough gold". "Leave" is always the last focus stop.

**9. Pause menu.** Dims the game to 40% brightness. Items: Resume (default), Build, Map, Settings, Abandon night, Save and quit. Build shows weapon, spell, stats with modifiers ("Finesse +2"), crit range ("Crit on 19-20"), perks, every relic with its description, and the Tale card. Abandon night asks "Abandon this night? It ends as if you fell. You keep your Embers." with "Keep playing" focused. Save and quit says "Your night resumes at the start of this room." (runs save per node, `save-and-settings.md`).

**10. Settings.** Tabs: Gameplay (show odds as needed roll, percent or both; show every attack roll; damage numbers on or off; roll speed Normal, Fast or Instant; dialogue text speed; erase profile with a double confirm). Display (fullscreen, window scale, screen shake 0 to 100%, reduce flashing, UI scale). Audio (master, music, effects, ambience, voice blips). Controls (rebinding and touch settings from `input-and-controls.md`). Every change previews immediately; Cancel reverts the tab, Back keeps it.

**11. Title screen.** Boot shows the logo and "Press any button" (sets the device, unlocks browser audio). Menu: Continue ("Continue night 7, Act 2", only with a saved run), Enter the tavern, Settings, Credits, Quit (desktop only). A first boot shows a one-line photosensitivity notice before the menu.

**12. End-of-night summary.** After the death fade and the bell (1.0 s), a full screen card: "Last orders." on death, "A hand won." on victory. Left: night number, Tale, how far ("Act 2, row 5"), time, what ended it (enemy icon and name). Middle: level reached, weapon, relic icons, crits, fumbles, checks passed ("5 of 7"). Right: Embers from rooms, then the gold line exactly as `run-economy.md` computes it ("87 gold: half is 43, makes 4 Embers"), then the total counting up over 1.0 s (accept skips). Bottom: "Something has changed in the tavern." when story flags changed; no spoilers. Accept returns to the tavern bar.

**13. Tavern prompts and dialogue.** Within interact range (`tavern-hub.md`) a patron shows name (Micro) and the prompt ("[E] Talk"; verbs: Talk, Read, Roll, Forge, Ledger, Descend). A speech-bubble "!" icon above a patron means unheard lines (Pillar 3). Dialogue box: panel 608x96 at (16, 256); portrait 64x64 at (24, 272); name Body at (100, 262); text Body from (100, 280), wrap width 508, up to 4 lines. Text types at 40 characters per second; accept completes the line, then advances. A bobbing chevron at the bottom right marks "more". Choices appear in a panel above the box; a choice with a check shows the same badge and odds as events. `map` opens a log of the last 50 lines. On touch, a tap anywhere advances; touch controls hide during dialogue. Plain replies take one tap; choices with a cost or check take two (tap to focus, tap to confirm).

### States and Transitions

| Screen | Opens from | Pauses game | Closes to |
|-|-|-|-|
| Title | boot, Save and quit | n/a | Tavern or resumed run |
| Tavern HUD and dialogue | title, end-of-night summary | dialogue only | run map (cellar door) |
| Run HUD | entering a room | no | modal screens, pause, summary |
| Run map | node finished, `map` action | yes | next node, or back (read-only) |
| Perk, event, merchant, Hearth | game events | yes | Run HUD or run map |
| Skill-check panel | event or dialogue option | yes | the screen that opened it |
| Pause, settings | `pause`, focus loss, pad disconnect | yes | previous screen |
| End-of-night summary | death, boss of Act 3 beaten | yes | Tavern |

### Interactions with Other Systems

Reads player HP, mana, XP and level (`player-controller.md`, `progression.md`), attack and save results (`combat.md`, `d20-resolution.md`), map state (`run-map.md`), events and outcomes (`events.md`), stock and prices (`run-economy.md`), tavern interactables (`tavern-hub.md`), lines and flags (`dialogue-and-story.md`), settings (`save-and-settings.md`), glyphs and device class (`input-and-controls.md`), names, icons and `balance.ui` (`game-data.md`). It never changes game state itself; it sends the player's choice back to the owning system.

## Formulas

1. **Text size on screen.** `size_css = f * t * S`, where f is the role size in viewport px (11 to 28), t the UI scale (1.0, 1.25, 1.5) and S the CSS px per viewport px (`input-and-controls.md`, 0.89 to 4). Auto default on touch: smallest t with `13 * t * S >= 12`, that is t >= 12 / (13 * S). Example 568x320 phone: S = 0.8875, t >= 1.04, so t = 1.25 and Body text is 14.4 CSS px. On 1280x720 desktop S = 2.0, t = 1.0, Body is 26 px; at 1920x1080, S = 3.0 and Body is 39 px.
2. **Touch target.** `h_min = ceil(44 / S)` viewport px. Example: S = 0.8875 gives 50 px; S = 1.0417 (667x375) gives 43 px; S = 1.6 gives 28 px. List rows on touch are `max(20, h_min)` tall.
3. **Right cluster edge.** `x_r = 634` with no touch overlay; `x_r = 640 - (74 + 20) * c - 6` with it (c from the touch layout). Example c = 1.24: x_r = 640 - 116.6 - 6 = 517.
4. **Map row height.** `y_r = 318 - (r - 1) * 38` for r = 1 to 8 (8 is the boss): 318, 280, 242, 204, 166, 128, 90, 52.
5. **Shown odds.** `need = DC - M`, `P = clamp((21 - need) / 20, 0.05, 0.95)`, where M is the sum of all modifiers (stat, relics, perks, situational; range about -1 to +8) and the clamp reflects natural 1 failing and natural 20 succeeding. Example: DC 12, Charm +2: need 10, P = 11 / 20 = 55%. DC 20 with M = 0: need 20, P = 5%. "Need" is shown as "need 2+" at minimum and "need 20" at maximum.
6. **Bar fill.** `w = floor(W * clamp(v / v_max, 0, 1))`, but at least 1 px while v > 0. Example: 1/110 HP on a 120 px bar gives 1.09, so 1 px, never an empty bar on a living player.

## Edge Cases

- **Two pop-ups at once** (a save during a crit): attack text is world space, the save card sits above the player; they never share a position. Skill checks never happen in real time.
- **Level-up during a boss fight**: the perk screen waits until the room is cleared; the "LEVEL UP" text still shows at once.
- **Several level-ups at once**: perk screens queue; the header shows "Level 5! (1 of 2)".
- **Relic gained while the strip is full**: the newest relic takes the last visible place for 2 s, then the strip shows "+N".
- **Boss with no phase thresholds**: no notches. Boss name longer than the bar: wrap is not allowed, the name shrinks to Micro.
- **Luck reroll offered with 0 Luck**: not offered. Natural 1 that cannot be rerolled (`d20-resolution.md`): the offer is not shown.
- **Merchant stock sells out**: the tile shows "Sold" and stays as a focus stop so focus never jumps.
- **Dialogue line longer than 4 lines at 150% scale**: the writer must split it; the content test checks line length against the box at 150%.
- **UI scale 150% on a 568x320 phone**: perk cards stack 1 visible plus side arrows (carousel) instead of 3 across.
- **Window resized mid-run**: layouts recompute on the next frame; the touch layout and text scale re-evaluate.
- **Pad disconnects on the end-of-night screen**: it already waits for accept, so nothing extra happens.

## Dependencies

| System | Direction | What |
|-|-|-|
| `input-and-controls.md` | this depends on | device class, glyphs, modal lock, touch scale c and S |
| `game-data.md` | this depends on | names, descriptions, icons, `balance.ui` |
| `player-controller.md`, `combat.md` | this depends on | HP, mana, hits, crits, fumbles, boss phases |
| `d20-resolution.md` | this depends on | roll, modifier list, DC, verdict, reroll permission |
| `progression.md` | this depends on | XP, level, perk offers |
| `run-map.md` | this depends on | node layout, reachability, node types |
| `events.md` | this depends on | text, options, checks, outcomes |
| `run-economy.md` | this depends on | stock, prices, Charm discount, gold to Ember conversion |
| `tavern-hub.md`, `dialogue-and-story.md` | this depends on | interactables, interact range, lines, choices, unheard-line flag |
| `save-and-settings.md` | this depends on | all settings values, run resume point |
| All of the above | depend on this | they display through it and must send their data in the shapes above |

## Tuning Knobs

All in `data/balance.json` section `ui` unless stated.

| Knob | Key | Default | Safe range | Affects |
|-|-|-|-|-|
| Low-health threshold | `low_hp_pct` | 0.25 | 0.15 to 0.35 | When the warning starts |
| Chip drain delay | `chip_delay_s` | 0.4 | 0.2 to 0.8 | How readable a hit's size is |
| Crit text life | `float_text_s` | 0.8 | 0.5 to 1.5 | Clutter versus readability |
| Save card life | `save_card_s` | 1.2 | 0.8 to 2.0 | Same |
| Check tumble time | `check_tumble_s` | 0.8 | 0.3 to 1.5 | Drama versus pace (Fast halves, Instant is 0) |
| Modifier step | `check_mod_step_s` | 0.15 | 0.05 to 0.3 | Same |
| Text speed | `dialogue_cps` | 40 | 20 to 120 | Reading pace |
| Relic strip cap | `relic_strip_max` | 10 | 6 to 14 | HUD width used |
| Banner time | `banner_s` | 1.2 | 0.8 to 2.0 | Interruption length |
| Dialogue log length | `dialogue_log_lines` | 50 | 20 to 200 | Memory versus reach |

## Visual/Audio Requirements

Art-director owns fonts (a pixel font legible at 10 px and clean at 125% and 150%), palette and icons; this doc owns sizes, positions and the non-colour cues. Sounds: die tumble and land, a bright sting on success or natural 20, a dull thud on failure or natural 1, coin on purchase, page turn on perk cards, heartbeat at low health.

## Game Feel

Crits feel like a punch: gold text, burst, the prototype's longer hit-stop. A failed check should sting but read as fair: the modifiers are on screen before the verdict.

## UI Requirements

This document is the UI requirement. Per-screen UX specs may follow in `design/ux/` and must not contradict it.

## Cross-References

`input-and-controls.md`, `game-data.md`, `player-controller.md`, `combat.md`, `d20-resolution.md`, `progression.md`, `run-map.md`, `events.md`, `run-economy.md`, `tavern-hub.md`, `dialogue-and-story.md`, `save-and-settings.md`, `design/accessibility-requirements.md` (to be written).

## Acceptance Criteria

1. No text on any screen renders below 10 viewport px (automated scan of Label and RichTextLabel font sizes).
2. On a 568x320 CSS touch viewport, UI scale defaults to 125% and every tappable element measures at least 44x44 CSS px (automated over 568x320, 667x375, 844x390).
3. Every screen at 150% UI scale on 640x360 shows no clipped or overlapping text (screenshot per screen in `production/qa/evidence/`).
4. With a greyscale filter, a tester can tell health from mana, crit from fumble, success from failure, every map node type and every relic rarity (playtest checklist, 10 of 10).
5. A skill check with roll 14, Charm +2, a +1 relic against DC 16 displays "14 + Charm 2 + [relic name] 1 = 17", "DC 16 (Hard)" and "SUCCESS".
6. An event option at DC 12 with Charm +2 shows "need 10+, 55%"; at DC 20 with +0, "need 20, 5%" (unit test of Formula 5).
7. A player at 1 HP shows a 1 px health fill and the cracked heart.
8. Accept during the die tumble skips to the full result within one frame.
9. On a failed rerollable check with Luck 2, the reroll offer appears with "Keep result" focused; with Luck 0 it does not appear.
10. Taking two level-ups from one kill shows two perk screens in order, labelled "1 of 2" and "2 of 2".
11. Every HUD and menu glyph changes to the new device's set within one frame of a device switch.
12. On touch, one tap on a reachable map node only focuses it; a second tap travels. A tap on an unreachable node does nothing.
13. The end-of-night summary's Ember line matches `run-economy.md`'s result for 0, 9, 10, 87 and 999 unspent gold.
14. "Reduce flashing" on: no full-screen flash occurs during a crit, level-up or low-health state (screen capture review).

## Open Questions

- Should odds show by default, or only after the first event (to keep early mystery)? Recommended: both on by default (Pillar 2).
- Damage numbers on by default? Recommended on; Christian to confirm.
