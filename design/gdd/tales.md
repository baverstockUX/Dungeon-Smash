# Tales (Run Variations)

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every night is a different tale; Home between nights

## Summary

A Tale is the story of one night, drawn from Old Tobin's Ledger before each run. It swaps enemies, bosses, events or room themes, adds a goal with a reward, and sets story flags the patrons react to. Five Tales from the concept plus three locked patron Tales; three are offered per run by weighted draw.

> **Quick reference**: Layer: `Feature` · Priority: `MVP` (3 Tales), `Alpha` (5), `Full Vision` (8) · Key deps: `Run Map, Events, Enemies, Dialogue and Story Flags`

## Overview

Every run has exactly one Tale. The Tale is a data record in `res://data/tales.json` made of modifiers the other systems already understand: enemy weight multipliers, boss swaps, inserted events, room themes, starting changes, a completion condition and rewards. Completing a Tale's condition during the run grants its in-run reward at once and, when the run ends (death or victory), writes `tale_completed.<id>` and any thread flags. A run can be won without completing its Tale, and a Tale can be completed on a run that later ends in death.

## Player Fantasy

"Tonight it's the rats." Choosing a Tale is choosing what kind of night it will be, like picking which story the bard tells. The player should feel the dungeon is the same place with a different mood each night, that their choice matters (Autonomy), and that finishing a Tale moves someone in the tavern a step closer to home.

## Detailed Design

### Core Rules

1. Before each run the player picks one Tale at Tobin's Ledger (`tavern-hub.md`). The cellar door stays shut until a Tale is chosen.
2. **Run 1** (`runs_started == 0`) offers only The Missing Brewer, the gentlest Tale ("The Ledger's thin tonight. Just the one.").
3. **Run 2 onwards** offers 3 Tales drawn from the unlocked set by the formula below (all of them if fewer than 3 are unlocked).
4. A Tale's modifiers apply for the whole run. Inserted events (ids and content in `events.md` § Tale Events) are guaranteed: if the target rows have no Event node, `run-map.md` converts one non-Fight, non-Treasure, non-Hearth node in range to an Event.
5. Tale non-player characters (Wendel, Tamsin, Rook) cannot be damaged and do not block movement.
6. Completion is checked live. On completion: a banner ("Tale complete: The Missing Brewer"), the reward is granted, and `run.tale_completed = true` is stored in the run save. **Exception:** when completion is the Act 3 boss fight itself (The Dealer's Shadow, The Founder's Stake), the reward relic is granted at the Tale's last story beat instead, so it is used in the run; completion, flags and Embers still wait for the condition.
7. At run end, if completed: `tale_completed.<id>` +1, listed flags set, and on the first ever completion `first_completion_embers` (20) Embers are added to the run's tally (`meta-progression.md`).
8. Every Tale changes the opening line of at least one boss (`data/dialogue/bosses.json`) and has a reaction line from each of the five patrons (`dialogue-and-story.md`, ids `<patron>_tale_<short>`).
9. Dice decide how a Tale goes, never whether its story beat happens: every inserted event's failure branch still advances the Tale, at a cost (Pillar 2). Only the player's own Leave choice can abandon it.

Reward relic ids and numbers are owned by `weapons-and-relics.md` (Tale relics table); the intents below match those numbers.

### The five Tales

**1. The Missing Brewer** (`missing_brewer`). Unlocked from run 1.
- *Setup:* Wendel Brack, who brews the Flagon's ale, went below at dusk to tap a new cask. His stool has been empty ever since.
- *Changes:* Act 1 row 2 gains event `brewer_barrels`: Wendel is wedged behind a barrel stack while rats gather. Options: Might DC 12 (shift the barrels), Charm DC 12 (coax him out), Wits DC 12 (find the drain tap). Success: rescued, no fight. Failure: the stack collapses into a 2-wave Fight (Rat Swarm, then Cellar Grunt and Rat Swarm), then rescued.
- *Completion:* reach the Act 1 row 7 Hearth with Wendel rescued.
- *Reward:* Cask of Healing Ale, a consumable with 3 draughts, each restoring 20 HP (1.0 s drink, interrupted by damage). Uses the consumable slot (`run-economy.md`); if full, the player chooses which to keep.
- *Flags:* `tale_completed.missing_brewer`; first completion only: `brenna_clues` +1 (Wendel saw a lantern in the cistern).
- *Boss line (Cellar Warden):* "Come for the brewer? Too late. Or too early. Down here it's the same thing."

**2. The Rat Court's Wager** (`rat_court`). Unlocked from run 2.
- *Setup:* The cellar rats have crowned a king and wagered the House they can hold the Cellars.
- *Changes:* Act 1 Rat Swarm spawn weight x2. Act 1 boss: Cellar Warden swapped for the Rat King. Event `rat_court_audience` in Act 1 rows 3 to 5: Charm DC 12 (bow and parley; success: Rat Swarms ignore you in the next Fight node) or Might DC 16 (threaten the court; success: 40 gold). Failure on either: a Fight against 2 Rat Swarms.
- *Completion:* defeat the Rat King.
- *Reward:* relic The Gnawed Crown (`gnawed_crown`, Uncommon: +1 Luck token on pickup; rats deal 25% less damage).
- *Flags:* `tale_completed.rat_court` (combat also writes `bosses_beaten.rat_king`).
- *Boss line (Rat King):* "Kneel, big thing. The court is in session, and you are the evidence."

**3. The Drowned Choir** (`drowned_choir`). Unlocks when `act_reached_max >= 2`.
- *Setup:* Singing rises through the drains. The drowned have formed a choir, and the verse they sing is the one stolen from Tobin.
- *Changes:* every Act 2 Event node draws from the `song` pool in `events.md` (Wits checks, DC 12 to 16), and the pool's Tale event `song_drowned_hymn` is pinned to Act 2 rows 2 to 4. Choir Wisp weight x1.5. The first Act 2 Elite node uses the elite Hollow Cantor (`hollow_cantor`) instead of the Siren Matron.
- *Completion:* defeat the Drowned Choirmaster.
- *Reward:* relic Drowned Hymnal (`drowned_hymnal`, Common: +1 to Wits checks, +10% spell power). Renamed from "Tuning Fork" to avoid confusion with the boss relic Choir Tuning Fork.
- *Flags:* `tale_completed.drowned_choir`; first completion only: `brenna_clues` +1 (a hammer song in the choir).
- *Boss line (Drowned Choirmaster):* "One voice is missing from our verse. Yours will do."

**4. A Debt Called In** (`debt_called_in`). Unlocked from run 2.
- *Setup:* Someone in the Flagon owes the House. Tonight the House sends its Debt Collector, and it has decided the debt is yours.
- *Changes:* start the run with 100 gold. Event `collectors_notice` in Act 1 rows 2 to 4 (pay 30 on account, study the hand for +2 against Collect, or tear it down). Ambush: the first Fight or Elite node entered on or after row 5 of Act 1 and of Act 2 gains a final wave, the Debt Collector, scaled to 50% (Act 1) or 75% (Act 2) of its Act 3 health and damage. Every Merchant offers "Settle the debt" for 150 gold (120 after the notice payment), and once per Merchant a Charm DC 12 haggle that lowers it by 50 for that Merchant (failure: no change).
- *Completion:* settle the debt at a Merchant, or defeat the Collector in any ambush. Either ends all ambushes.
- *Reward:* settled: relic Receipt in Full (`receipt_in_full`, Common: Merchant prices -10%). Fought: relic Collector's Ledger (`collectors_ledger`, Uncommon: +20% gold from all sources; cut from the 25% intent to match an Uncommon's value).
- *Flags:* `tale_completed.debt_called_in`, `last_run.debt_outcome` (`settled` or `fought`).
- *Boss line (Cellar Warden):* "The Collector's been asking after you. I said I'd keep you warm for him."

**5. The Ember Wedding** (`ember_wedding`). Unlocks when total Tale completions (sum of all `tale_completed.*`) reach 2.
- *Setup:* Sixty years ago a wedding party went down for the good wine. The bride, Tamsin Ashby, wagered her ring to win back her groom, Rook Fenner, and lost. The party has been burning ever since.
- *Changes:* Fight rooms in Acts 1 and 2 use the `ember` room theme (braziers; burning floor tiles that call a Finesse save, DC 12, for half damage). Act 1 Cellar Grunts are swapped for Cinder Guests (`cinder_guest`; same moveset; leave a 2 s fire patch on death). Events `brides_ring` (Act 1 rows 3 to 6; Charm DC 12, or buy back the stake for 40 gold) and `grooms_toast` (Act 2 rows 2 to 5; Wits DC 12, or 60 gold); failure on either turns into a Fight in flames, then the rescue.
- *Completion:* both rescues done and the Act 2 row 7 Hearth reached.
- *Reward:* relic Ember Vow (`ember_vow`, Rare: crits set enemies burning, and attacks on burning enemies get +1 crit range, so a base character crits on 19 to 20, within the 17 to 20 cap of `d20-resolution.md`).
- *Flags:* `tale_completed.ember_wedding`.
- *Boss line (Cellar Warden):* "Uninvited guest. There's always one."

### Locked patron Tales

These unlock from story flags and are **pinned**: guaranteed one slot in every offer until drawn once.

**6. The Coalhand Lantern** (`coalhand_lantern`). Unlocks when `brenna_clues >= 2` and `hands_won >= 1`.
- *Setup:* A lantern burns in the deepest pool of the cistern. Hal Coalhand wagered the House for a way out for his sister, lost, and became its Lantern-Keeper.
- *Changes:* Act 2 boss: Drowned Choirmaster swapped for the Lantern-Keeper (`lantern_keeper`; Hal, bound; the player wins by breaking 3 chains on his lantern while he attacks; he is never killed). Event `smiths_mark` in Act 2 rows 2 to 4: Wits DC 16 to read his hammer marks; success gives the condition `smiths_insight`, +2 to saves against the Lantern-Keeper's specials.
- *Completion:* break the lantern. *Reward:* relic Hal's Lantern (`hals_lantern`, Rare: Hearth Rest heals 45% instead of 30% and gives 1 Luck; the act-transition heal becomes 40%).
- *Flags:* `tale_completed.coalhand_lantern`, `brenna_brother_found = true`.
- *Boss line (Lantern-Keeper):* "Don't. Brenna's waiting, I know. That's why you have to beat me properly."

**7. The Dealer's Shadow** (`dealers_shadow`). Unlocks when `hands_won >= 2`.
- *Setup:* Ysolde's shadow does not sit when she sits. Tonight it walks down the cellar stairs ahead of you.
- *Changes:* Act 3 Dice Imp weight x2. Event `dealers_table` in Act 3 rows 3 to 5: the Shadow deals three checks in turn (Wits DC 12, Charm DC 12, Finesse DC 16), each success +1 Luck token (cap 3). The truth about Ysolde is revealed after the third check whatever the results.
- *Completion:* resolve the Dealer's Table and defeat the Croupier's Champion. *Reward* (granted when the Dealer's Table resolves, rule 6): relic Ysolde's Shaved Die (`ysoldes_shaved_die`, Rare: once per act, the first natural 1 on a skill check or saving throw counts as a 10). Renamed from "Loaded Die" to avoid a clash with the boss relic The Loaded Die.
- *Flags:* `tale_completed.dealers_shadow`, `ysolde_truth = true`.
- *Boss line (Croupier's Champion):* "Your dice-reader sends her regards. She always did deal from the bottom."

**8. The Founder's Stake** (`founders_stake`). Unlocks when `hands_won >= 2` and `mara_wager_told` (set by Mara's beat M4).
- *Setup:* Edric Vell's deed is in the vault. It is signed twice.
- *Changes:* event `edrics_cellar` in Act 1 rows 2 to 4 (Wits DC 12 to find Edric's journal; success +1 Luck). In Act 3 the row 4 Treasure is replaced by the `deed_room` event (no check; the second signature is read).
- *Completion:* read the deed and enter the Act 3 boss arena. *Reward* (granted when the deed is read, rule 6): relic Edric's Signet (`edrics_signet`, Uncommon: +2 to Charm checks and Charm saves).
- *Flags:* `tale_completed.founders_stake` (Mara's beat M5 then sets `mara_truth`).
- *Boss line (Croupier's Champion):* "The Vell girl sent you? Her grandfather sat where you stand. He lost too, eventually."

### Unlock order

| Order | Tale | Unlock condition | Scope tier |
| --- | --- | --- | --- |
| 1 | The Missing Brewer | Start | MVP |
| 2 | The Rat Court's Wager | `runs_started >= 1` | MVP |
| 3 | A Debt Called In | `runs_started >= 1` | MVP |
| 4 | The Drowned Choir | `act_reached_max >= 2` | Alpha |
| 5 | The Ember Wedding | 2 total Tale completions | Alpha |
| 6 | The Coalhand Lantern | `brenna_clues >= 2`, `hands_won >= 1` | Full Vision |
| 7 | The Dealer's Shadow | `hands_won >= 2` | Full Vision |
| 8 | The Founder's Stake | `hands_won >= 2`, `mara_wager_told` | Full Vision |

A Tale whose required act is not in the build (`content.acts_available` in `data/balance.json`) never unlocks.

### States and Transitions

Per Tale: `Locked` > `Unlocked` (pinned if a patron Tale and never drawn) > `Offered` > `Active` (chosen this run) > `Completed this run` or `Failed this run` (run ended first) > back to `Unlocked`.

### Interactions with Other Systems

`run-map.md` applies node conversions and boss swaps when generating each act; `events.md` supplies inserted events and the `song` pool; `enemies.md` reads weight multipliers and swaps; `rooms-and-floors.md` reads room themes; `weapons-and-relics.md` owns reward relics; `run-economy.md` owns the debt service and the Cask; `meta-progression.md` pays first-completion Embers; `tavern-hub.md` shows the Ledger; `dialogue-and-story.md` reads the flags.

## Formulas

**Offer weight** for unlocked, non-pinned Tale *i*:

`w_i = B_i x N_i x R_i`

| Variable | Meaning | Value / range |
| --- | --- | --- |
| B_i | Base weight from `data/tales.json` | 10 (safe 1 to 20) |
| N_i | Novelty: 2.0 if `tale_completed.i == 0`, else 1.0 | 1.0 to 4.0 |
| R_i | Repeat damper: 0.25 if *i* was last run's Tale, else 1.0 | 0 to 1 |

Draw: fill up to 1 slot with the oldest-unlocked pinned Tale, then fill the remaining slots by weighted draw without replacement, `P(i) = w_i / sum(w)` recomputed after each pick.

*Worked example.* Five Tales unlocked, none pinned. Last run was The Missing Brewer (completed). Rat Court completed once; Debt, Choir and Wedding never completed. Weights: Brewer 10 x 1 x 0.25 = 2.5; Rat Court 10; Debt 20; Choir 20; Wedding 20; total 72.5. First pick: P(Debt) = 20 / 72.5 = 27.6%, P(Brewer) = 3.4%. If Debt is drawn, the second pick's total is 52.5.

**Debt arithmetic.** Starting gold 100 versus a 150 settlement means the player must earn 50 gold (0 after a successful haggle, 20 after paying 30 on account) before settling, which forces a real choice between shopping and paying. The run economy check (`run-economy.md`) puts Act 1 income before row 5 at about 100 gold, so settling in Act 1 costs the Act 1 shop.

## Edge Cases

- **Fewer than 3 Tales unlocked:** offer all unlocked Tales; no empty slots are shown.
- **Two or more pinned Tales:** only the oldest-unlocked takes the pinned slot; the others are pinned in later offers (one per offer).
- **Inserted event's target rows hold only Fight, Treasure or Hearth nodes:** the run map converts the leftmost Fight node outside row 1 to the Event.
- **Two inserted events target the same node:** the second moves to the next row in its range; if none is left, to any Event node in the act.
- **Rescue failure branch Fight is lost:** the run ends as a normal death; the Tale is not completed.
- **Player chooses Leave at a rescue event:** the Tale cannot complete this run; no penalty beyond that.
- **Player settles the debt with exactly 150 gold:** allowed; gold drops to 0.
- **Collector ambush lands on an Elite node:** the Collector is an extra final wave after the Elite.
- **Rat King and the Ember Wedding swap both touch Act 1:** cannot happen; only one Tale per run.
- **Dealer's Shadow relic granted, then the player dies to the Champion:** the relic was used; the Tale is not completed and no Embers are paid.
- **Tale completed, then the run is quit and resumed:** completion is in the run save; resuming keeps it.
- **Victory without completion:** the hand counts; the Tale does not.

## Dependencies

| System | Direction | Contract |
| --- | --- | --- |
| `run-map.md` | depends on | Node conversion, boss swap at act generation |
| `events.md` | depends on | Events `brewer_barrels`, `rat_court_audience`, `song_drowned_hymn`, `collectors_notice`, `brides_ring`, `grooms_toast`, `smiths_mark`, `dealers_table`, `edrics_cellar`, `deed_room`; the `song` pool |
| `enemies.md` | depends on | `rat_king`, `debt_collector` scaling, `hollow_cantor`, `cinder_guest`, `lantern_keeper` |
| `weapons-and-relics.md` | depends on | Tale relics `gnawed_crown`, `drowned_hymnal`, `receipt_in_full`, `collectors_ledger`, `ember_vow`, `hals_lantern`, `ysoldes_shaved_die`, `edrics_signet` |
| `d20-resolution.md` | depends on | DCs, saves, crit cap |
| `run-economy.md` | depends on | Starting gold, Merchant settlement, consumable slot, Cask of Healing Ale |
| `dialogue-and-story.md` | depended on by | Flags and reaction lines |
| `tavern-hub.md` | depended on by | Ledger offer UI |
| `meta-progression.md` | depended on by | First-completion Embers |
| `game-data.md`, `save-and-settings.md` | depends on | `data/tales.json` schema; run save holds `tale_id`, `tale_progress` |

## Tuning Knobs

`data/tales.json` unless stated.

| Knob | Default | Safe range | Effect |
| --- | --- | --- | --- |
| `base_weight` (per Tale) | 10 | 1 to 20 | How often a Tale is offered |
| `novelty_mult` | 2.0 | 1.0 to 4.0 | Pull towards unseen Tales |
| `repeat_mult` | 0.25 | 0 to 1 | Pull away from last run's Tale |
| `offer_count` (`data/balance.json`) | 3 | 2 to 4 | Choice breadth |
| `first_completion_embers` | 20 | 10 to 50 | Meta reward for a new Tale |
| `debt_start_gold` / `debt_amount` / `debt_haggle_cut` | 100 / 150 / 50 | 50 to 200 / 100 to 250 / 25 to 75 | Debt pressure |
| `collector_scale_act1` / `_act2` | 0.5 / 0.75 | 0.3 to 1.0 | Ambush difficulty |
| `ember_wedding_unlock_completions` | 2 | 1 to 4 | When the fifth Tale appears |
| Rescue and event DCs | 12 (16 for "hard" options) | 8 to 20 | Odds in Tale events |

## Visual/Audio Requirements

Each Tale has a Ledger illumination (one 64 by 64 px vignette) and a title sting (2 s). The `ember` room theme needs a palette swap, brazier props and fire-tile animation.

## Game Feel

Picking a Tale is a small ritual: Tobin opens the book, three pages fan out, the chosen page glows and the others close. The banner on completion should land like a crit.

## UI Requirements

Ledger screen: 3 pages showing name, one-line setup, run changes as 2 to 3 icons, reward icon, and a "New" seal if never completed. See `hud-and-menus.md`.

## Cross-References

`game-concept.md` (Tales table), `dialogue-and-story.md` (beats, reaction lines), `tavern-hub.md` (Ledger), `events.md` (Tale events), `weapons-and-relics.md` (Tale relics).

## Acceptance Criteria

1. On a fresh save, the Ledger offers exactly one Tale, The Missing Brewer.
2. On run 2 the Ledger offers Missing Brewer, Rat Court and Debt Called In.
3. Over 10,000 simulated offers with the worked example's flags, Debt is the first pick 27.6% (plus or minus 1%) of the time.
4. In the same simulation, The Missing Brewer (last run's Tale) is the first pick 3.4% (plus or minus 1%) of the time.
5. A pinned Tale appears in every offer until it is chosen once.
6. With The Rat Court's Wager active, the Act 1 boss is the Rat King on 20 out of 20 seeded runs.
7. Every inserted event appears on its act map in 100 out of 100 seeded map generations.
8. Failing the `brewer_barrels` check leads to a Fight, after which Wendel is rescued.
9. Completing a Tale then dying writes `tale_completed.<id>` and shows the Tale in the death tally.
10. With `content.acts_available = 1`, The Drowned Choir never unlocks.
11. Under The Dealer's Shadow, `ysoldes_shaved_die` is owned before the Act 3 boss arena loads on 20 of 20 seeded runs that reach the Dealer's Table.

## Open Questions

- Should completed patron Tales stay in the Ledger for replay? (Proposed: yes, unpinned.)
- Do Tales need difficulty ratings on the page for Achievers?
