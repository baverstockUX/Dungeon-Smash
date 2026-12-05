# Events and Skill Checks

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: The dice tell the story (primary); Every night is a different tale; Home between nights

## Summary

Event nodes present a short scene with 2 to 4 choices; most choices are d20 skill checks against a DC with visible odds, Luck rerolls and tiered outcomes. Fourteen original events across three acts, a data format, and the hooks Tales use to add or reshape events.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` · Key deps: `d20 Resolution, Run Map, Run Economy, Tales, Dialogue and Story Flags`

## Overview

An Event node opens a small interlude room (`rooms-and-floors.md`) with a figure or object; interacting opens the event panel: a title, up to 320 characters of text, and choices. A choice is either certain (a trade) or a skill check: d20 + stat modifier + situational bonuses vs a DC (Easy 8, Medium 12, Hard 16, Heroic 20), with natural 20 always succeeding and natural 1 always failing (`d20-resolution.md`). The panel shows the stat, every modifier, the DC and the success chance before the player commits. Outcomes apply effects from a closed vocabulary (gold, healing, relics, Luck, flags, a fight). The event for each node is chosen at map generation from the act's pool, preferring events the profile has never seen.

## Player Fantasy

The tabletop moment: the game master describes a scene, you choose how to handle it, you pick up the die. A Might character smashes the strongbox; a Finesse character picks it; a Charm character talks the rats out of their pot. Aesthetics (MDA): Narrative and Discovery, with Challenge in the gamble. Autonomy (SDT): every event has a safe option and riskier options whose odds depend on the build. Relatedness: some events carry the patrons' threads (Brenna's brother, Ysolde's token, Tobin's verses) back to the tavern.

## Detailed Design

### Core Rules

1. **Structure.** Event = id, acts, title, text, 2 to 4 choices. Every event has at least one zero-risk choice (Leave or a certain trade).
2. **Choice.** Label (≤ 40 characters), optional `requires` (gold, relic, flag), optional `check` {stat, DC}, and outcomes: `success`, `failure`, optional `great` (total ≥ DC + 5, or natural 20) and optional `fumble` (natural 1). Without a check, the choice has one `result`.
3. **Unmet requirements** show the choice greyed with the reason ("Needs 15 gold").
4. **Before rolling**, the panel shows: stat name and modifier, each situational bonus by source (relic, condition, Tale), the DC with its name, and the success chance (F1). Pillar 2.
5. **Roll.** A 1.2 s d20 animation; the total and outcome tier are shown. On failure, if the player has a Luck token, the panel offers "Spend Luck to reroll"; the reroll replaces the first result.
6. **Event damage is never lethal**: `damage_pct` cannot reduce HP below 1. No single roll ends a run.
7. **Leaving** an event ends it; events never trap the player.
8. **Gold and XP values** in the tables are final for the event's act (Act 2 values already include ×1.5 gold, Act 3 ×2, per `enemies.md` F1).

### Effects Vocabulary (closed list, validated by `game-data.md`)

`gold`, `lose_gold`, `heal_pct`, `damage_pct`, `max_hp`, `xp`, `luck`, `relic {rarity}`, `lose_relic {rarity}`, `consumable {id}`, `spell_scroll {random | choice_of_2}`, `condition {id}`, `stat_run {stat or choice, +1}`, `set_flag {flag, value or inc}`, `start_fight {tag, budget}`, `map_effect {free_next_row}`, `weapon_upgrade`, `nothing`.

Event conditions (last a number of combat rooms, shown on the HUD): **Brave** +1 Might, 2 rooms. **Hangover** -1 Finesse, 2 rooms. **Inspired** +2 to the next skill check. `start_fight` loads a Fight room via `rooms-and-floors.md` with the given tag and budget, normal XP, gold and Embers. `stat_run` respects the +5 cap from `progression.md`. `max_hp` cannot reduce max HP below 50.

### Event Selection

At map generation (`run-map.md`) each Event node draws an `event_id` with the `events` stream:
- Eligible: `acts` contains the act, `requires_flags` are met, not tale-only (unless that Tale is active), not already assigned this run.
- Weight = `weight` × 2 if the profile has never seen it × the active Tale's multiplier.
- Empty pool: the fallback event "A Quiet Corner" (rest: heal 10%; or search: +20 gold × Gold_mult).
- On completion: `event_seen.<id>` += 1 in the profile.

### The Events

Damage and healing are % of max HP. Rewards in gold are final for the act.

**Act 1: The Cellars**

**E1 The Leaking Cask** (`a1_leaking_cask`): a cask weeps something dark through its staves, smelling of honey and smoke.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Drink deep | Might DC 8 | Heal 30%, Brave | 8% damage, Hangover |
| Bottle some | Wits DC 12 | 2 Healing Draughts (heal 25% each) | Cask bursts: 5% damage |
| Leave | None | Nothing | |

**E2 Bones and Bets** (`a1_rat_dice`): rats in thimble hats roll knucklebones on an upturned crate; one pushes the pot your way.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Wager 15 gold (needs 15) | Charm DC 12 | Stake back, +45 gold, +1 Luck | Lose the 15 |
| Palm a bone and cheat | Finesse DC 16 | +45 gold, +1 Luck | The rats riot: `start_fight {rats, 6}` |
| Leave | None | Nothing | |

**E3 The Locked Strongbox** (`a1_strongbox`): an iron box bolted to the floor, its lock clogged with cobwebs. (Worked example in F3.)

| Choice | Check | Success | Great (≥ 17) | Failure |
| - | - | - | - | - |
| Force it open | Might DC 8 | +45 gold | | Jammed: 8% damage |
| Pick the lock | Finesse DC 12 | +35 gold | +35 gold, Common relic | Needle trap: 10% damage |
| Leave | None | Nothing | | |

**E4 The Rat-Catcher in the Pantry** (`a1_ratcatcher`): a rat-catcher hangs trussed from a meat hook, deeply embarrassed.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Cut him down | None | +1 Luck; flag `ratcatcher_freed` | |
| Haggle first | Charm DC 12 | +30 gold, +1 Luck; flag `ratcatcher_freed` | He wriggles free and bolts: nothing |
| Leave him hanging | None | Flag `ratcatcher_left` (Pip has words) | |

**E5 The Candle Shrine** (`a1_candle_shrine`): an altar drowned in centuries of wax; three candles still burn.

| Choice | Check | Success | Great (≥ 21) | Failure |
| - | - | - | - | - |
| Offer blood | None | -20 max HP, +1 to a stat of your choice (run) | | |
| Offer 30 gold (needs 30) | None | Heal 30%, +1 Luck | | |
| Read the wax-script | Wits DC 12 | Random spell scroll | Choose 1 of 2 scrolls | Time slips away: nothing |
| Leave | None | Nothing | | |

**Act 2: The Drowned Cistern**

**E6 The Sunken Reliquary** (`a2_reliquary`): a chest under three feet of black water, chained to a statue's wrist.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Dive for it | Might DC 12 | Uncommon relic | Half-drowned: 15% damage |
| Fish with a hook | Finesse DC 16 | Uncommon relic, +45 gold | The hook snaps: nothing |
| Leave | None | Nothing | |

**E7 The Choir's Audition** (`a2_audition`, tag `song_eligible`): pale singers stop mid-hymn and turn to you, expectant.

| Choice | Check | Success | Great (≥ 17) | Failure |
| - | - | - | - | - |
| Sing | Charm DC 12 | +1 Luck, heal 15% | Also Inspired | Off-key: `start_fight {choir, 6}` |
| Hum along softly | Wits DC 8 | +1 Luck, heal 10% | | Nothing |
| Leave | None | Nothing | | |

**E8 A Voice in the Drain** (`a2_drain_voice`): something in the drain offers trades in a wet whisper.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Trade blood | None | -10 max HP, +100 gold | |
| Trade a trinket (needs a Common relic) | None | Lose a random Common relic, gain a random Uncommon relic | |
| Bargain harder | Charm DC 12 | +135 gold, no cost | It takes offence: -10 max HP, +45 gold |
| Leave | None | Nothing | |

**E9 The Waterlogged Ledger** (`a2_ledger`, tag `song_eligible`): a drowned clerk's ledger lists debts owed to "the House".

| Choice | Check | Success | Failure |
| - | - | - | - |
| Read it | Wits DC 12 | +40 XP, +1 Luck; flag `lore.house_ledger` | The ink runs: +10 XP |
| Peel the gilt edging | None | +30 gold | |
| Leave | None | Nothing | |

**Act 3: The Croupier's Vault**

**E10 The Faceless Dealer** (`a3_faceless_dealer`): a dealer with no face lays three cards down. "Hold, or draw?"

| Choice | Check | Success | Failure |
| - | - | - | - |
| Hold | None | +60 gold | |
| Draw | Charm DC 16 | Rare relic | Lose 40 gold (or 15% damage if under 40 gold) |
| Leave | None | Nothing | |

**E11 The Forged Chit** (`a3_forged_chit`): a clerk's desk, blank vault passes and a seal.

| Choice | Check | Success | Great (≥ 17) | Failure |
| - | - | - | - | - |
| Forge a pass | Finesse DC 12 | `map_effect free_next_row`, +40 gold | Also +40 more gold | Alarm: `start_fight {vault, 6}` |
| Bluff the clerk's ghost | Charm DC 8 | `map_effect free_next_row`, +40 gold | | Nothing |
| Leave | None | Nothing | | |

**E12 The Smith's Mark** (`a3_smiths_mark`, tag `story`, `requires_flags`: `brenna_brother_found` false; weight ×3 while `brenna_brother_seen` is false): a vault chain as thick as an arm, every link stamped with the Coalhand mark. Someone forged the House's chains, and signed them.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Break a link | Might DC 16 | `weapon_upgrade` (Coalhand steel); flag `brenna_brother_seen` | 15% damage; flag `brenna_brother_seen` |
| Read the stamps | Wits DC 12 | +1 Luck; flag `brenna_brother_seen` | Flag `brenna_brother_seen` |
| Leave | None | Flag `brenna_brother_seen` | |

E12 is a clue, not the rescue: Hal is found only through The Coalhand Lantern (`tales.md`), which alone sets `brenna_brother_found`. E12 leaves the pool once that flag is set.

**E15 The Bell Chamber** (`a2_bell_chamber`, act 2, tag `song_eligible`): drowned bells hang over black water, each one a note of a broken tune.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Ring them in order | Wits DC 12 | Uncommon relic | A bell cracks: 10% damage |
| Hum to the bells | None | Heal 25% | |
| Leave | None | Nothing | |

F3 check at 130 max HP: Ring at Wits +0 = 0.45 × 150 - 0.55 × 13 = 60.4 (best flat); Hum when wounded = 2 × 32.5 = 65 (best wounded). R1 to R4 pass.

**E13 The Dice-Reader's Token** (`a3_ysolde_token`, tag `story`): among spilled chips lies a carved token bearing Sister Ysolde's sigil.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Pocket it | None | Flag `ysolde_token` (she notices at the tavern) | |
| Study it | Wits DC 16 | +50 XP; `ysolde_truth_clues` += 1 | Flag `ysolde_token` |
| Leave it | None | Nothing | |

**Any act**

**E14 The Lost Verse** (`any_lost_verse`, acts 1 to 3, tag `story`): a scrap of song pinned under a candle stub, in Old Tobin's hand, folded round a few coins.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Take it | None | `tobin_verses` += 1; heal 10%, +15 × Gold_mult gold | |
| Sing it now | Charm DC 12 | `tobin_verses` += 1; heal 20%, Inspired | `tobin_verses` += 1; heal 5% |

### Tale Events

One or more tale-only events per Tale (`tale_only: <tale_id>`), pinned by `tales.md` and placed by `run-map.md` step 6 (row ranges below). They follow R1 and R4; like `story` events they are exempt from R2 and R3. Per `tales.md` rule 9, a failed check still advances the Tale (at a cost); only Leave, which Core Rule 7 always offers, can abandon it. Tale progress is written with `set_flag {run.tale_progress.<key>, true}`: `run.*` keys live in the run save (`tale_progress`), not in the profile flag list. Gold is final for the act.

**Vocabulary additions** (to be registered in `game-data.md`): `relic {id}` grants a named relic (alongside `relic {rarity}`); a check-less event may be split into `rounds` (T8). Tale conditions last until the stated point, not a number of rooms: **Rat Parley** (`rat_parley`): Rat Swarms in the next Fight node are neutral until hit. **Smith's Insight** (`smiths_insight`): +2 to saves against the Lantern-Keeper's specials, this run (`enemies.md`). **Collector's Tell** (`collectors_tell`): +2 to saves against the Debt Collector's Collect, this run.

| # | Event (id) | Tale | Placement |
| - | - | - | - |
| T1 | The Brewer in the Barrels (`brewer_barrels`) | `missing_brewer` | Act 1 row 2 |
| T2 | The Rat Court (`rat_court_audience`) | `rat_court` | Act 1 rows 3 to 5 |
| T3 | The Drowned Hymn (`song_drowned_hymn`, tag `song_eligible`) | `drowned_choir` | Act 2 rows 2 to 4 |
| T4 | The Bailiff's Notice (`collectors_notice`) | `debt_called_in` | Act 1 rows 2 to 4 |
| T5 | The Bride's Ring (`brides_ring`) | `ember_wedding` | Act 1 rows 3 to 6 |
| T6 | The Groom's Toast (`grooms_toast`) | `ember_wedding` | Act 2 rows 2 to 5 |
| T7 | The Smith's Mark (`smiths_mark`) | `coalhand_lantern` | Act 2 rows 2 to 4 |
| T8 | The Dealer's Table (`dealers_table`) | `dealers_shadow` | Act 3 rows 3 to 5 |
| T9 | Edric's Cellar (`edrics_cellar`) | `founders_stake` | Act 1 rows 2 to 4 |
| T10 | The Deed Room (`deed_room`) | `founders_stake` | Replaces the Act 3 row 4 Treasure |

**T1 The Brewer in the Barrels** (`brewer_barrels`): Wendel Brack is wedged behind a toppled barrel stack, and the rats are gathering.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Shift the barrels | Might DC 12 | `run.tale_progress.wendel_rescued`; +15 XP | The stack collapses: `start_fight {brewer_collapse, 8}` (wave 1 Rat Swarm; wave 2 Cellar Grunt and Rat Swarm), then rescued |
| Coax him out | Charm DC 12 | As above | As above |
| Find the drain tap | Wits DC 12 | As above, and heal 10% | As above |
| Leave | None | Nothing (the Tale cannot complete) | |

**T2 The Rat Court** (`rat_court_audience`): a rat in a bottle-cap crown holds court on an upturned keg.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Bow and parley | Charm DC 12 | Condition `rat_parley` | `start_fight {rats, 6}` (2 Rat Swarms) |
| Threaten the court | Might DC 16 | +40 gold | `start_fight {rats, 6}` |
| Leave | None | Nothing | |

**T3 The Drowned Hymn** (`song_drowned_hymn`): the choir parts and leaves one gap in its ranks, the shape of a person.

| Choice | Check | Success | Great (≥ 21) | Failure |
| - | - | - | - | - |
| Sing the missing line | Wits DC 16 | +1 Luck, heal 20% | Also Inspired | Off-key: `start_fight {choir, 6}` |
| Hum the harmony | Wits DC 12 | +1 Luck, heal 10% | | 5% damage |
| Leave | None | Nothing | | |

**T4 The Bailiff's Notice** (`collectors_notice`): a notice nailed to a beam: your name, a sum, and the House's seal.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Pay 30 on account (needs 30) | None | `lose_gold 30`; `run.tale_progress.debt_paid_30`: the settlement costs 30 less at every Merchant (120, or 70 haggled) | |
| Study the handwriting | Wits DC 12 | Condition `collectors_tell` | Nothing |
| Tear it down | Might DC 12 | +20 gold (coins nailed behind it) | Splinters: 5% damage |
| Leave | None | Nothing | |

**T5 The Bride's Ring** (`brides_ring`): Tamsin Ashby, veil smouldering, kneels at a card table where her ring still sits as the stake.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Plead for the ring | Charm DC 12 | `run.tale_progress.tamsin_rescued`; +1 Luck | The table bursts into flame: `start_fight {ember, 6}`, then rescued |
| Buy back the stake (needs 40) | None | `lose_gold 40`; rescued | |
| Leave | None | Nothing (the Tale cannot complete) | |

**T6 The Groom's Toast** (`grooms_toast`): Rook Fenner raises a glass of fire and waits for someone to answer his toast.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Answer the toast | Wits DC 12 | `run.tale_progress.rook_rescued`; heal 15% | `start_fight {ember, 6}`, then rescued |
| Buy back the stake (needs 60) | None | `lose_gold 60`; rescued | |
| Leave | None | Nothing (the Tale cannot complete) | |

**T7 The Smith's Mark** (`smiths_mark`): hammer marks cut into a drowned pillar, in a rhythm Brenna would know: two beats and a rest.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Read the marks | Wits DC 16 | Condition `smiths_insight` | The marks blur: nothing |
| Copy them for Brenna | None | Flag `brenna_brother_seen` | |
| Leave | None | Nothing | |

**T8 The Dealer's Table** (`dealers_table`): Ysolde's shadow shuffles a deck with no cards in it and deals three hands. Three `rounds` in one panel; each round also offers Fold (nothing); Leave is offered before round 1 only. Luck above the cap of 3 is lost.

| Round | Choice | Check | Success | Failure |
| - | - | - | - | - |
| 1 | Read the cards | Wits DC 12 | +1 Luck | Nothing |
| 2 | Call the bluff | Charm DC 12 | +1 Luck | Nothing |
| 3 | Palm the last card | Finesse DC 16 | +1 Luck | 10% damage |

After round 3, whatever the results: `run.tale_progress.dealers_table_resolved`, the truth about Ysolde is shown, and `relic {id: ysoldes_shaved_die}`.

**T9 Edric's Cellar** (`edrics_cellar`): a locked wine bay with "E.V." burned into the lintel.

| Choice | Check | Success | Failure |
| - | - | - | - |
| Search for the journal | Wits DC 12 | +1 Luck; flag `lore.edric_journal` | +10 XP |
| Take a dusty bottle | None | +20 gold | |
| Leave | None | Nothing | |

**T10 The Deed Room** (`deed_room`): Edric Vell's deed lies open under glass. It is signed twice.

| Choice | Check | Result |
| - | - | - |
| Read the second signature | None | `run.tale_progress.deed_read`; `relic {id: edrics_signet}` |
| Leave | None | Nothing (the Tale cannot complete) |

### How Tales Add Events

`data/tales.json` (owned by `tales.md`) may: add tale-only event ids to pools (`add_events`); multiply weights (`event_weights`); pin an event to a node (`pins`, applied by `run-map.md`); restrict an act to a tagged pool (`pool_tag`); and transform events by tag. Events may carry `text_by_tale` overrides for any Tale.

**The `song` pool.** Under "The Drowned Choir", every Act 2 Event node draws only from events tagged `song_eligible`: E7 The Choir's Audition, E9 The Waterlogged Ledger, E15 The Bell Chamber and T3 The Drowned Hymn (pinned). The Tale sets `pool_tag: song_eligible` and `transform {tag: song_eligible, act: 2, check_stat: wits, dc_min: 12, text_key: text_song}`, so every check in the pool rolls Wits at DC 12 to 16 (E7's Hum rises from DC 8 to 12) and shows its song text. A random route meets about 1.2 Act 2 Event nodes (`run-economy.md`), so 4 song events rarely run out; if they do, the fallback "A Quiet Corner" plays with song text.

### Data Format

`data/events.json`, one object per event:

```json
{"id": "a1_strongbox", "acts": [1], "weight": 1.0, "tags": [], "tale_only": null,
 "requires_flags": [], "title": "The Locked Strongbox", "text": "An iron box bolted to the floor...",
 "choices": [
  {"label": "Force it open", "check": {"stat": "might", "dc": 8},
   "success": {"text": "The hinges give.", "effects": [{"gold": 45}]},
   "failure": {"text": "It jams on your fingers.", "effects": [{"damage_pct": 0.08}]}},
  {"label": "Pick the lock", "check": {"stat": "finesse", "dc": 12},
   "success": {"effects": [{"gold": 35}]},
   "great": {"effects": [{"gold": 35}, {"relic": "common"}]},
   "failure": {"effects": [{"damage_pct": 0.10}]}},
  {"label": "Leave", "result": {"effects": [{"nothing": true}]}}]}
```

### States and Transitions

CLOSED → OPEN (panel shown) → CHOSEN → ROLLING (1.2 s) → RESULT → (LUCK_OFFER on failure with Luck) → RESOLVED (effects applied, `event_seen` updated) → exit to map, or FIGHT for `start_fight` then exit.

### Interactions with Other Systems

`d20-resolution.md` rolls checks on the `events` stream and spends Luck; `run-map.md` assigns events and applies `map_effect`; `run-economy.md` applies gold; `weapons-and-relics.md` grants relics, scrolls and `weapon_upgrade`; `progression.md` applies XP and `stat_run`; `dialogue-and-story.md` reads the flags; `tales.md` adds and transforms events.

## Formulas

**F1 Check chance**: `p = clamp((21 - DC + mod + bonus) / 20, 0.05, 0.95)`. Great: `p_great = clamp((21 - (DC + 5) + mod + bonus) / 20, 0.05, 0.95)` (natural 20 always great). Example: Finesse +1 vs DC 12: (21 - 12 + 1) / 20 = 50%; great 25%.

**F2 Luck reroll**: `p_luck = 1 - (1 - p)²`. At p = 0.45: 1 - 0.3025 = 0.70.

**F3 Choice value**: `EV = p × V(success) + p_great × (V(great) - V(success)) + (1 - p) × V(failure)`. Value units (assumed gold equivalents; `run-economy.md` owns final prices): 1 gold = 1; 1 HP = 1 (2 while below 50% HP, when survival matters more); Luck token 40; consumable 35; spell scroll 100; `map_effect` 40; `weapon_upgrade` 100; Common relic 90, Uncommon 150, Rare 240; condition ±20; max HP 3 per point; XP 0.5 per point; `stat_run` +1 = 120; a `start_fight` outcome about +4 (XP and gold minus HP lost). Worked example E3 at expected max HP 110 (8% = 9 HP, 10% = 11 HP):
- Force at Might +0: 0.65 × 45 - 0.35 × 9 = 26.1. At Might +3: 0.80 × 45 - 0.20 × 9 = 34.2.
- Pick at Finesse +0: 0.45 × 35 + 0.20 × 90 - 0.55 × 11 = 27.7. At Finesse +3: 0.60 × 35 + 0.35 × 90 - 0.40 × 11 = 48.1.
- So Pick is best for a flat character, Force for a Might build: no dominated choice.

**F4 Design rules** (checked by a script over `data/events.json`):
- R1: every event has a choice with EV ≥ 0 and no check.
- R2: the best choice's EV at all mods +0 lies in 20 to 80 × Gold_mult(act).
- R3: every non-Leave choice without a `requires` item or gold cost is the best choice for at least one profile: all stats +0; one stat at +3 and others +0; or "wounded" (HP below 50%).
- R4: no outcome's `damage_pct` exceeds 0.15.
- Events tagged `story` (E12 to E14) are exempt from R2 and R3: their value is narrative. R1 and R4 still apply.

Spot checks: E2 Wager at Charm +0 = 0.45 × 85 - 0.55 × 15 = 30.0 (best flat); Cheat at Finesse +3 = 0.40 × 85 + 0.60 × 4 = 36.4. E10 Hold 60; Draw at Charm +3 = 0.40 × 240 - 0.60 × 40 = 72. E5 Blood = -60 + 120 = 60 (best flat); Gold when wounded = -30 + 40 + 2 × 33 = 76; Read at Wits +3 = 0.60 × 100 + 0.35 × 30 = 70.5.

## Edge Cases

- **Requirement met when the event opened but gold spent since**: impossible; requirements are checked when the panel opens and the event is modal.
- **Luck token offered on a natural 1**: allowed; Luck rerolls any check (brief). The fumble pity rule applies to attack rolls only (`d20-resolution.md`).
- **`lose_relic` with no matching relic**: the choice is greyed by its `requires`.
- **Damage to 1 HP then `start_fight`**: allowed but the panel warns "You are badly hurt" before a fight-risk choice when HP < 25%.
- **`max_hp` at the floor (50)**: "Offer blood" and "Trade blood" are greyed.
- **`stat_run` on a stat at +5**: that stat is not offered.
- **`map_effect free_next_row` on row 7**: the next row is the Boss row; the effect is wasted, so the choice is greyed in row 7 (never occurs: row 7 is Hearth).
- **Pool exhausted in a run**: fallback "A Quiet Corner".
- **Story flag already set** (E12 after the brother is found): event removed from the pool via `requires_flags`.
- **Degenerate: Luck hoarding for Rare relic gambles (E10)**: Luck is capped at 3 (brief) and each reroll costs one; E10 appears at most once per run.

## Dependencies

| Doc | Direction | Contract |
| - | - | - |
| `d20-resolution.md` | Uses | Check rules, DC names, Luck, `events` stream. |
| `run-map.md` | Both | Assigns `event_id`; applies `map_effect`. |
| `rooms-and-floors.md` | Uses | Interlude rooms; `start_fight` room selection. |
| `run-economy.md` | Both | Gold effects; value units in F3 must match its prices. |
| `weapons-and-relics.md` | Uses | Relics by rarity, spell scrolls, consumables, `weapon_upgrade`. |
| `progression.md` | Uses | XP, `stat_run`, the +5 cap. |
| `tales.md` | Used by | Tale-only events, pins, weights, transforms. |
| `dialogue-and-story.md` | Provides | Flags `ratcatcher_*`, `brenna_brother_*`, `ysolde_*`, `tobin_verses`, `lore.*`, `event_seen.*`. |
| `game-data.md` | Uses | Schema and the closed effects vocabulary. |
| `hud-and-menus.md` | Uses | Event panel and condition icons. |

## Tuning Knobs

| Knob | File | Default | Safe range | Category |
| - | - | - | - | - |
| `events.unseen_weight_mult` | balance.json | 2.0 | 1 to 4 | Gate |
| `events.great_margin` | balance.json | 5 | 4 to 8 | Curve |
| `events.roll_anim_time` | balance.json | 1.2 s | 0.6 to 2.0 | Feel |
| `events.max_damage_pct` | balance.json | 0.15 | 0.1 to 0.2 | Gate |
| `events.value_units` | balance.json | F3 values | ±30% | Curve |
| Per-event `weight`, DCs, rewards | events.json | tables above | DC ±4; rewards ±30% | Curve |

## Visual/Audio Requirements

A framed panel over the interlude room; a large physical d20 rolling on the table; dice clatter, a rising note on great success, a dull thud on fumble.

## Game Feel

The die lands in 1.2 s with a 0.1 s pause before the result text; modifiers slide in one by one, so the player sees why they won or lost.

## UI Requirements

Panel fits 640 × 360: text ≤ 320 characters, ≤ 4 choices, each showing stat icon, DC name and number, and success % (Luck reroll % shown on hover or focus). Fully navigable by keyboard, gamepad and touch.

## Cross-References

`d20-resolution.md`, `run-map.md`, `rooms-and-floors.md`, `run-economy.md`, `weapons-and-relics.md`, `progression.md`, `tales.md`, `dialogue-and-story.md`, `game-data.md`, `hud-and-menus.md`.

## Acceptance Criteria

1. Data validator: every event has 2 to 4 choices, a zero-risk choice, effects only from the vocabulary, text ≤ 320 characters, labels ≤ 40.
2. Script: R1 to R4 pass for all events in `data/events.json`.
3. Unit test: F1 returns 0.65 for mod +0 vs DC 8, and 0.05 for mod -1 vs DC 20 (natural 20 floor).
4. Unit test: event damage at 5 HP with `damage_pct` 0.15 of 120 max HP leaves the player at 1 HP.
5. Unit test (seeded): with a fixed seed, each Event node receives the same `event_id` on regeneration; no event repeats within a run.
6. Integration test: a failed check with 1 Luck offers a reroll; accepting consumes the token; with 0 Luck no offer appears.
7. Integration test: under "The Drowned Choir", E7 and E9 in Act 2 roll Wits and show song text.
8. Integration test: any E12 outcome sets `brenna_brother_seen` and never `brenna_brother_found`; T8 grants `ysoldes_shaved_die` after round 3 whatever the three results; every T event (T1 to T10) appears on its act map when its Tale is active, in 100 of 100 seeded generations.
9. Screenshot evidence: the event panel at 640 × 360 shows stat, modifiers, DC and success % for each checked choice.
10. Playtest: at least 70% of testers can say why a check succeeded or failed (modifier and DC) right after it resolves.

## Open Questions

- F3 value units are assumptions pending `run-economy.md` prices.
- Event conditions (Brave, Hangover, Inspired) may merge with the Fortune Roll boons and banes in `d20-resolution.md`.
