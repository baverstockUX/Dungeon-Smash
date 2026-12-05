# Tavern Hub: the Hollow Flagon

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Home between nights; The dice tell the story

## Summary

The Hollow Flagon is a walkable side-on room, 72 tiles wide, where every run begins and ends. The player walks between the patrons to choose a Background (first run), a Tale, roll the Fortune die, optionally forge or buy, and then opens the cellar door. After a run the bell rings, Tobin tells the night in two lines, and Embers are tallied.

> **Quick reference**: Layer: `Presentation` · Priority: `MVP` · Key deps: `Dialogue and Story Flags, Tales, Meta Progression, d20 Resolution, Save and Settings`

## Overview

The hub is one hand-built Godot scene (`res://src/tavern/hollow_flagon.tscn`) using the same player controller as the dungeon, with attacks disabled. Every service is a person or an object in the room: the Ledger is a book on a lectern, the Fortune Roll is a real die thrown on Ysolde's table, the forge is an anvil, run history is a notice board. There are no hub menus outside these. The room reads story flags to change what it looks and sounds like (rain, clock, light), so progress is visible on the walls, not only in text.

## Player Fantasy

Warm light, rain on the glass, a fire you want to stand next to. You are bruised from the last night and the room is glad to see you anyway. It is cosy and slightly wrong: the clock never moves, the kegs never empty, faint regulars sit at a table nobody serves. The tavern should feel like a place you live in, not a menu you pass through (Pillar 3), and the walk from the bar to the cellar door should feel like gathering courage.

## Detailed Design

### Core Rules: layout

Scale follows `player-controller.md` R15: 16 px tiles, a 48 px (3-tile) Newcomer, a 640 by 360 viewport. Room geometry is authored in tiles and is final at this scale (as in `rooms-and-floors.md`); every speed, and every distance measured from the player (interaction range, proximity reactions, jump props), is the prototype value doubled. Screen-space values (letterbox bars, prompt plates) are unchanged.

Room 72 by 22.5 tiles (1152 by 360 px); floor surface at tile row 19 (y = 304 px). The 640 px viewport shows 40 tiles, so the camera follows horizontally (look-ahead 64 px, vertical locked). Positions are tile x-coordinates of each interaction point, left to right.

| # | Area | Tiles | Interaction point | Contents |
| --- | --- | --- | --- | --- |
| 1 | Entrance | 0 to 4 | Front door x 2 | Door to the old road, coat hooks, window 1 (x 4 to 6) |
| 2 | Bar with Mara | 7 to 17 | Mara x 13 | Counter, taps, the clock (x 12, above), the bell (x 15, above). Return spawn: stool at x 11 |
| 3 | Tobin's hearth corner | 20 to 29 | Ledger lectern x 21, Tobin x 25 | Hearth (x 26 to 29) on a 2-tile raised step, Tobin's chair |
| 4 | Brenna's forge alcove | 32 to 40 | Brenna x 37 | Stone arch, forge (x 33 to 35), anvil (x 37), window 2 (x 41 to 43) |
| 5 | Ysolde's dice table | 44 to 50 | Ysolde x 48 | Round table (x 45 to 47), candle, the ghost regulars' table behind (x 44, background layer) |
| 6 | Pip by the kegs | 52 to 60 | Pip, patrols x 53 to 58 | Keg rack (x 57 to 60), a 4-tile (64 px) stack of kegs to jump on |
| 7 | Notice board | 62 to 64 | Board x 63 | Run history, the Croupier's card (after hand 3) |
| 8 | Cellar door | 66 to 71 | Door x 68 | Heavy door, stairs down, cold draught particles; right wall at x 72 |

A bench at x 18 to 19 (2 tiles high), the hearth step and the keg stack let the first visit teach walking, jumping and double jumping without a prompt (game-brief, First minute). Prop heights are the prototype's doubled, so they sit at the same share of the jump (full jump 114.6 px, `player-controller.md` F1). Walking end to end at the run speed of 300 px/s takes 3.8 s (the prototype's 7.7 s halved, because the room keeps its tile size; see Open Questions).

### Core Rules: interactions

1. **Walk up.** An interaction point is in range when the player is grounded and within 3 tiles (48 px) horizontally. If two are in range, the nearer wins.
2. **Prompt.** A small plate appears above the point: the interact glyph for the active device (keyboard, gamepad or touch button, `input-and-controls.md`) and a verb: Talk, Read the Ledger, Roll, Look, Descend, Step outside.
3. **Talk.** Interact opens a conversation: the patron turns to face the player, 16 px letterbox bars (screen space) slide in (0.25 s), the line chosen by `dialogue-and-story.md` plays, then the patron's menu shows: their service (if any), Chat, Leave. Movement is locked while the box is open; Cancel closes it at any time.
4. **Services:** Mara: change Background (from run 2). Tobin: the Ledger (also reachable at the lectern). Ysolde: Fortune Roll. Brenna: the forge (`meta-progression.md`). Pip: tonight's one consumable, bought with Embers (stock and price in `meta-progression.md`). Notice board: run history. Front door: step outside.
5. **The front door** opens onto rain and the old road. Walking through fades out (0.5 s) and the player re-enters through the same door, dripping. The first time sets `front_door_tries` +1 and Mara has a line for it (writer task).
6. Attacks, spells and dodge rolls are disabled in the tavern; jump and double jump work (`player-controller.md` R13b).

### Core Rules: pre-run flow

1. **First run only: Background.** The game opens with the Newcomer stepping in at the front door. Mara's first line ends by asking who they were before the rain. Choice of four, each +1 to one stat for every run: Dockhand (Might), Cutpurse (Finesse), Hedge Scholar (Wits), Travelling Player (Charm). Further Backgrounds unlock through story flags (roster and kits in `meta-progression.md`). From run 2, Mara's menu offers "Tell it differently" to change it, free. Sets `background`.
2. **Tale choice** at Tobin or the lectern: the Ledger shows the offer from `tales.md`. Required. Changeable freely until descent.
3. **Fortune Roll** at Ysolde's table. Required, once per visit. The result is saved the moment the die lands, so reloading cannot reroll it.
4. **Optional:** forge, Pip's item, notice board, chatting.
5. **Cellar door.** If anything required is missing, the door does not open and the missing patron calls out (for example Tobin: "Not without a tale, friend."). Otherwise the prompt reads "Descend: the night begins". Confirm: `runs_started` +1, run saved, door opens, the Newcomer walks down the stairs (1.2 s), fade to the Act 1 map (`run-map.md`).

### Fortune Roll

Ysolde shakes and throws a d20 that bounces across her table (1.2 s physical animation). Arithmetic, stream and pity are owned by `d20-resolution.md` (R11, F4); this section owns the presentation and the prize table, and the two must match.

1. **Row.** A natural 20 is row 20, the major boon, and nothing else reaches it. Otherwise the row is the natural plus pity P plus the Fortune bonus F, clamped to 1 to 19 (Formulas).
2. **Pity.** After two bad results in a row (rows 1 to 7), the next roll gets +5. A natural 1 under pity lands on row 6 (with F 0), so pity also keeps the player off the Cursed row.
3. **Fortune bonus.** F is 0 to 2, bought in meta progression (`meta-progression.md`), and is added to every Fortune Roll.
4. **Advantage.** A source granting advantage or disadvantage on `fortune` rolls two dice and keeps one (`d20-resolution.md` R7); a kept 20 is row 20.
5. **Luck reroll.** The player may spend the run's starting Luck token to reroll once, whatever the first result (both dice if advantage applied). The second result stands and the token is gone for the run. A reroll keeps the first roll's P.
6. **Streak update.** The bad streak updates once, from the result that stands: it resets to 0 after any roll that used P or any row of 8 or more, otherwise a row of 1 to 7 adds 1.
7. **Result plate.** Shows every non-zero term, in the order the roll panel uses: `d20 (11) + pity 5 + fortune 1 = 17`. A natural 20 shows "NATURAL 20" and row 20 whatever the terms.

| d20 | Band | Name | Effect (this run only) |
| --- | --- | --- | --- |
| 1 | Cursed | The House's Mark | -15 max HP and start with 0 Luck tokens |
| 2 | Minor bane | Sour Ale | -1 to your first 3 skill checks |
| 3 | Minor bane | Light Purse | Merchant prices +15% in Act 1 |
| 4 | Minor bane | Cold Hearth | Your first Hearth heals 20% instead of 30% |
| 5 | Minor bane | Loose Tongue | DCs +2 in the first Event of the run |
| 6 | Minor bane | Bad Company | One extra Cellar Grunt in the first Fight's first wave |
| 7 | Minor bane | Thin Soup | Start the run at 85% HP |
| 8 | Minor boon | Lucky Penny | +1 Luck token |
| 9 | Minor boon | Full Purse | +30 gold |
| 10 | Minor boon | Steady Hand | +1 to your first 3 skill checks |
| 11 | Minor boon | Warm Meal | +10 max HP for Act 1 |
| 12 | Minor boon | Friendly Face | Merchant prices -10% in Act 1 |
| 13 | Minor boon | Second Wind | Your first Hearth heals 45% instead of 30% |
| 14 | Boon | Trinket | A random Common relic |
| 15 | Boon | Pick of the Pair | Choose 1 of 2 random Common relics |
| 16 | Boon | Scroll Under the Table | A random spell scroll |
| 17 | Boon | Coin and Charm | +1 Luck token and +30 gold |
| 18 | Boon | Keen Eye | Crit range +1 for Act 1 (within the 17 to 20 cap) |
| 19 | Boon | Patron's Gift | Choose a Common relic or a random spell scroll |
| 20 | Major boon | The House Blinks | A random Uncommon relic and +1 Luck token |

Luck never exceeds 3 (`d20-resolution.md`). No row can end a run (Pillar 2). Rows live in `data/fortune.json`.

### Core Rules: return flow

1. **Death.** Hit-stop, 0.5 s slow motion, fade to black (1.0 s). The bell tolls three times over black (2.4 s). Fade in: the Newcomer is slumped on the stool at x 11 and sits up (0.8 s).
2. **Victory** (Champion or Final Hand beaten). The bell rings once, bright, and the patrons raise their tankards. If a hand was won, the camera pans to the change it made (window, clock or cellar door) for 2.0 s before the tale.
3. **Tobin's tale of the run.** Two caption lines at the top of the screen, assembled from fragments in `data/dialogue/tobin_tales.json`: line 1 from the Tale, Background and weapon; line 2 from the outcome, killer and act. Example: "On the night of the Rat Court's Wager, a dockhand took a borrowed warhammer below, / and fell to a Mould Caster in the Cellars, still swinging." Whispered until `hands_won >= 1`, then half-sung.
4. **Embers tallied.** A parchment panel counts up each source (0.4 s per line): Mara's tip, rooms, elites, bosses, won hand, Tale (first completion), gold converted. Lines worth 0 are skipped. The total flies to the Ember counter. Any input skips the animation; the values were committed to the save at run end, before this flow started.
5. Control returns; the run is logged to the notice board.

### Ambient life

- **Mara** polishes a tankard (8-frame loop); every 8 to 14 s she glances up at the clock.
- **Tobin** rocks in his chair turning Ledger pages; every 10 to 16 s he mouths a song silently (audibly from hand 1).
- **Brenna** strikes the anvil three times every 6 to 10 s: spark particles, forge light pulse.
- **Ysolde** shuffles dice in her palm; every 12 to 20 s she throws one, looks, and covers it with her hand before anyone can see.
- **Pip** walks x 53 to 58 at 80 px/s with pauses of 2 to 4 s; every 30 to 45 s he runs a tankard to the bar and back. Within 6 tiles (96 px) of the player he stops and faces them.
- **Ghost regulars**: three seated silhouettes at 35% opacity, never interactable. They lift their tankards when the bell rings. Each won hand, one of them stands and leaves through the front door on the next return (Full Vision).
- **Fire**: hearth and forge are `PointLight2D` sources whose energy wanders plus or minus 15% at 4 to 8 Hz, with ember particles.
- **Rain** streaks on windows 1 and 2, a rain loop, and lightning every 40 to 90 s with thunder 1 to 3 s later.
- **Night progress**: hand 1, drizzle (rain at 40% intensity); hand 2, the clock ticks and reads 12:01; hand 3, grey light at the window edges and the Croupier's card on the cellar door; Final Hand won, sunlight.
- **Sound**: room tone, low murmur, fire crackle by proximity, a cold drip near the cellar door that rises within 8 tiles (room zones, measured in tiles of the room, not doubled).

### Immersion rules

1. Every service is diegetic: a person or an object, never a hub menu.
2. The tavern shows no HUD except the Ember counter (top right) and prompts.
3. No loading screen between tavern and cellar: the door and stairs are the transition.
4. Integer pixel scaling only; conversations use letterbox bars, never zoom.
5. Every visit has at least one candle marker or a visible change (Pillar 3 design test).

### States and Transitions

`Arriving` (return flow) > `Free roam` > `Conversation` or `Service` (Ledger, Fortune, forge, Pip, board) > `Free roam` > `Descending` (cellar door) > run. First run inserts `Background` after Mara's first line.

### Interactions with Other Systems

Opens dialogue (`dialogue-and-story.md`), the Ledger (`tales.md`), the forge and Pip's stock (`meta-progression.md`), rolls through `d20-resolution.md`, reads and writes flags and run history through `save-and-settings.md`, draws prompts and panels through `hud-and-menus.md`.

## Formulas

**Fortune row** (same formula as `d20-resolution.md` F4, which owns it). `row = 20` if the kept natural is 20; otherwise `row = clamp(d + P + F, 1, 19)`.

| Variable | Type | Range | Meaning |
| --- | --- | --- | --- |
| d | int | 1 to 20 | Kept natural d20 |
| P | int | 0 or 5 | Pity: 5 if `fortune_bad_streak >= 2`, else 0 |
| F | int | 0 to 2 | Fortune bonus from meta progression (`meta-progression.md`) |
| `fortune_bad_streak` | int | 0 to 2 | Consecutive standing results in rows 1 to 7; reset to 0 by a result of 8 or more, and after any roll that used P |
| row | int | 1 to 20 | Prize table row; bonuses never reach row 20 |

Output range 1 to 20; bounded by the clamp, no unusable values. The major boon stays a natural 20 only. With P a natural 1 lands on row 6 (F 0), so pity also saves the player from the Cursed row; with any F of 1 or more the Cursed row is unreachable.

| Case | Cursed | Minor bane | Minor boon | Boon | Major boon |
| --- | --- | --- | --- | --- | --- |
| P 0, F 0 | 5% | 30% | 30% | 30% | 5% |
| P 0, F 2 | 0% | 25% (d 1 to 5) | 30% | 40% | 5% |
| P 5, F 0 | 0% | 10% (d 1 or 2) | 30% | 55% | 5% |

*Worked example.* Two bad nights in a row (rows 3 and 6). Tonight `P = 5`, `F = 0`, the die shows 11: row 16, Scroll Under the Table. The streak resets to 0, `last_run.pity_applied = true` and `pity_triggered_total` +1 (flags read by `dialogue-and-story.md`).

**Embers tally** (`E_run` of `meta-progression.md`, which owns the rates). `E = floor(5 + E_nodes + E_tale + 25 x won) + E_gold`.

| Variable | Type | Range | Meaning |
| --- | --- | --- | --- |
| 5 | int | 5 | Mara's tip, every run end |
| E_nodes | float | 0 to about 310 | Sum over acts of `M_act x (4 x Fights + 10 x Elites + 25 x boss)` (`meta-progression.md`, `run-economy.md`) |
| E_tale | int | 0 or 20 | 20 on a Tale's first completion (see Open Questions) |
| won | int | 0 or 1 | A hand was won |
| E_gold | int | 0 to about 25 | `floor(G x 0.5 / 10)`, G unspent gold at run end (`run-economy.md`) |

*Example:* death in Act 1 with `E_nodes = 26`, first completion of The Missing Brewer, 87 gold: floor(5 + 26 + 20 + 0) + floor(4.35) = 51 + 4 = 55 Embers.

## Edge Cases

- **Player quits during the return flow:** Embers and flags were saved at run end; on relaunch the player stands at the bar and the tally does not replay.
- **Player quits after the Fortune Roll, before descent:** the result is kept; Ysolde says the die has already spoken.
- **Reroll with Luck lands on Cursed:** row 1 applies; Luck is already 0.
- **Luck reroll after a pity roll:** the reroll keeps P = 5; the streak resets afterwards.
- **Luck reroll of a bad first result that lands on a good row:** only the standing result updates the streak, so the streak resets to 0.
- **Natural 20 with pity or F:** row 20; the terms are shown but do not change the row.
- **Lucky Penny or Coin and Charm with Luck already 3:** the token is lost; the plate shows "Luck full".
- **Two interaction points in range** (Tobin and the lectern): nearer wins; ties go to the patron.
- **Pip patrolling when the player presses interact:** Pip stops on the spot; the interaction point moves with him.
- **Player stands in the cellar doorway during the return flow:** spawn is always the stool at x 11.
- **First run, player walks to the cellar door first:** the door stays shut; Mara calls the Newcomer over.
- **Background changed between runs:** applies from the next run; the notice board keeps the old one for past runs.
- **Touch, no keyboard:** the prompt plate is itself tappable.

## Dependencies

| System | Direction | Contract |
| --- | --- | --- |
| `dialogue-and-story.md` | depends on | Line selection, candle marker, Tobin's tale fragments |
| `tales.md` | depends on | Ledger offer and Tale data; Tale first-completion Embers |
| `meta-progression.md` | depends on | Forge catalogue, Pip's stock and price, Ember rates (`E_run`), Fortune bonus F, Background roster |
| `d20-resolution.md` | depends on | Seeded d20, Fortune arithmetic and pity, Luck reroll, Luck cap, crit cap |
| `player-controller.md` | depends on | Hub mode (R13b), run speed, scale (R15) |
| `save-and-settings.md` | depends on | Flags, `fortune_bad_streak`, pending Fortune result, `run_history` |
| `hud-and-menus.md` | depends on | Prompts, dialogue box, Ledger, tally and board panels |
| `run-map.md` | depended on by | Receives the run start (Tale, Background, Fortune effects) |
| `weapons-and-relics.md` | depends on | Common and Uncommon relic pools for Fortune rows 14, 15, 19, 20 |
| `events.md` | depended on by | Reads Fortune rows 2, 5 and 10 (first-check and first-Event modifiers) |
| `enemies.md` | depended on by | Reads Fortune row 6 (extra Cellar Grunt) |
| `game-data.md` | depends on | `data/fortune.json`, `data/dialogue/tobin_tales.json` |

## Tuning Knobs

| Knob | File | Default | Safe range | Effect |
| --- | --- | --- | --- | --- |
| `fortune_pity_bonus` / `fortune_pity_streak` | `data/balance.json` section `d20` (owned by `d20-resolution.md`) | 5 / 2 | 3 to 6 / 2 to 3 | Strength of the bad-luck rescue; bad rolls before pity |
| Fortune row effects | `data/fortune.json` | table above | per row | Run start power swing |
| `interact_range_px` | `data/balance.json` | 48 | 32 to 80 | Prompt forgiveness |
| `run_history_max` | `data/balance.json` | 10 | 5 to 20 | Runs on the notice board |
| `tally_line_seconds` | `data/balance.json` | 0.4 | 0.2 to 0.8 | Tally pace |
| Ambient intervals | `data/tavern_ambient.json` | as listed | 0.5x to 2x | Liveliness versus noise |

## Visual/Audio Requirements

Warm candlelit palette against the cold dungeon (art bible). Patrons 48 to 64 px tall with idle loops as listed. Die animation with a readable final face at native resolution. Bell (toll and victory variants), dice clatter, anvil, rain, fire, murmur. Music: a soft tavern theme that thins when the player stands within 6 tiles of the cellar door.

## Game Feel

A full pre-run visit should take 60 to 120 s for a returning player who chats with one or two patrons, and under 30 s for one who only does the required steps. The Fortune Roll is the hub's peak moment: the die must bounce, hesitate and land with weight.

## UI Requirements

Prompt plate, dialogue box with letterbox bars, Ledger (book), Fortune result plate with terms, tally parchment, notice board list, Ember counter. Specified in `hud-and-menus.md`.

## Cross-References

`game-concept.md` (Story, cast), `game-brief.md` (First minute), `dialogue-and-story.md`, `tales.md`, `meta-progression.md`, `player-controller.md` R15 (scale).

## Acceptance Criteria

1. On a fresh save the player starts at the front door (x 2), and the cellar door does not open until a Background, a Tale and a Fortune Roll are done.
2. Every interaction point listed in the layout table shows its prompt within 48 px and not beyond 49 px.
3. A Fortune Roll with `fortune_bad_streak = 2`, F 0 and natural 1 gives row 6; with natural 20 gives row 20; with natural 19 gives row 19. With F 2, no pity and natural 1 gives row 3; natural 18 gives row 19 (unit tests).
4. Over 10,000 seeded rolls with no bonus, each band's frequency is within 1% of 5/30/30/30/5.
5. Quitting after the Fortune Roll and relaunching shows the same result and no new roll.
6. After a death, the bell plays, the player appears at x 11, Tobin's two lines show, and the tally total equals the formula for the run's logged values.
7. With 87 gold left, `E_nodes = 26`, a first Tale completion and no hand won, the tally shows 55.
8. Luck tokens never exceed 3 after any Fortune row.
9. With `hands_won = 2`, the clock reads 12:01 and its second hand moves; with `hands_won = 0` it reads 11:59 and is still (screenshot evidence).
10. Attack and spell inputs do nothing in the tavern; jump and double jump work.
11. The scene holds 60 fps in the browser build with all ambient effects on (performance budget in architecture).
12. The Luck reroll is offered exactly once per Fortune Roll, only while the starting token is held; after it the plate shows the second result and the streak updates from that result only (unit test).
13. Walking from x 2 to x 68 at full run speed takes 3.5 s plus or minus 0.1 s.

## Open Questions

- Should the forge and Pip's item be locked on the first visit to keep onboarding short? (Proposed: Brenna and Pip only talk on run 1.)
- Does the front door ever lead anywhere after the ending?
- At the 48 px scale the end-to-end walk halved to 3.8 s. Widen the room (for example to 96 tiles) to restore the "gathering courage" walk, or keep it short for quick restarts? Decide in the first feel pass; owner Christian.
- `E_tale` (20 Embers on a Tale's first completion) is not in `meta-progression.md` `E_run`; the owner of Ember rates must add it or this line goes.
