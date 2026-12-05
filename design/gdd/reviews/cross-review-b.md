# Cross-Document Review B

> **Date**: 2026-12-05
> **Scope**: `events.md`, `weapons-and-relics.md`, `run-economy.md`, `meta-progression.md`, `tales.md`, `dialogue-and-story.md`
> **Read only**: `run-map.md`, `rooms-and-floors.md`, `enemies.md`
> **Mode**: owner away; decisions taken, open questions listed at the end

## 1. Tale events (events.md)

| Conflict | Resolution |
| --- | --- |
| `events.md` had no events for the Tales; its format example `tale_missing_brewer` (Act 2, female brewer, "cask of healing ale" on success) contradicted `tales.md` (`brewer_barrels`, Act 1 row 2, Wendel) | Example removed. New § Tale Events: T1 to T10 covering all ten ids in `tales.md` (`brewer_barrels`, `rat_court_audience`, `song_drowned_hymn`, `collectors_notice`, `brides_ring`, `grooms_toast`, `smiths_mark`, `dealers_table`, `edrics_cellar`, `deed_room`), in the existing table format with DCs and outcomes |
| Drowned Choir and A Debt Called In had no inserted event | Added `song_drowned_hymn` (pinned Act 2 rows 2 to 4) and `collectors_notice` (Act 1 rows 2 to 4); `tales.md` updated |
| `song` pool undefined; E7's Hum at DC 8 broke the Tale's "DC 12 to 16" | Pool = E7, E9, new E15 `a2_bell_chamber`, T3. Transform gains `dc_min: 12` and a `pool_tag` key |
| E12 `a3_smiths_mark` (Act 3) set `brenna_brother_found`, but `tales.md` and `enemies.md` place Hal in the Act 2 cistern as the Lantern-Keeper | E12 is now a clue: sets only `brenna_brother_seen`; only The Coalhand Lantern sets `brenna_brother_found`. Acceptance criterion 8 rewritten |
| Tale events need named relics, multi-round checks and act-long conditions | Vocabulary additions: `relic {id}`, `rounds`, conditions `rat_parley`, `smiths_insight` (the id `enemies.md` already uses), `collectors_tell`. Tale progress uses `run.tale_progress.*` run-save keys |

## 2. Tale relics (weapons-and-relics.md, tales.md)

All 8 defined with ids, rarity, grant trigger and numbers (Tale relics table, #22 to #29).

| Conflict | Resolution |
| --- | --- |
| Tale relic "Loaded Die" shared its name with boss relic The Loaded Die | Renamed Ysolde's Shaved Die (`ysoldes_shaved_die`) |
| Tale relic "Tuning Fork" next to boss relic Choir Tuning Fork | Renamed Drowned Hymnal (`drowned_hymnal`) |
| Dealer's Shadow and Founder's Stake complete at the Act 3 boss, which ends the run, so their relics would never be used | New `tales.md` rule 6 exception: relic granted at the last story beat (Dealer's Table resolved; deed read). Completion, flags and Embers unchanged |
| Collector's Ledger intent +25% gold from all sources is worth about 190 gold, above an Uncommon (150) | Cut to +20% (about 150) |
| Relic effect keys | Tale relics use the `events.md` keys where they exist; 12 new keys listed for `game-data.md` to register |

## 3. Meta progression

| Conflict | Resolution |
| --- | --- |
| 20 Embers per first Tale completion missing (stated in `tales.md` rule 7) | Added to sources, `E_run` formula (`20 x T_first`), sink table, criteria |
| Pip's stock had prices but no weights | Stock table: Draught 30 / 8, Firepot 25 / 7, Tonic 20 / 6, Ale 25 / 5 (expected 6.6 Embers) |
| No Fortune bonus purchase | Ysolde's Blessing: rank I 100 Embers (`runs_started >= 5`), rank II 200 (rank I and `hands_won >= 1`); F = 0 to 2, added to the Fortune Roll d20. Relic outcome 14+ rises 35% to 45%. Core plus Blessing (1,920) lands about run 16, inside the 12 to 18 target, helped by about 100 Tale Embers |
| Tales unlock table and "3 Tales start unlocked" (criterion 10) contradicted `tales.md` (run 1 offers only the Brewer; Choir at `act_reached_max >= 2`; Wedding at 2 completions) | Table replaced with a pointer to `tales.md`; criterion 10 now matches `tales.md` criterion 1 |
| Debtor background used `tale_completed.a_debt_called_in` | Fixed to `tale_completed.debt_called_in` |
| Spear condition `stats.best_act` had no owner | Now `act_reached_max >= 2` |

## 4. Gold and Ember check against real node frequencies

Random-route node counts per act from the `run-map.md` weights (row 2 restrictions, row 4 Treasure met with probability 0.35, no Hearth in row 6): Fights 3.33 / 3.17 / 3.10, Events about 1.2, Elites 0.37 / 0.48 / 0.60, Merchants 0.37, Treasure 0.55, against the reference path's 2 / 1 / 1 / 1 / 1. Enemy gold per Fight from `rooms-and-floors.md` budgets and spawn weights: 15.8 / 17.1 / 17.4 against 18.

| Currency | Reference | Random route | Difference | Action |
| --- | --- | --- | --- | --- |
| Gross gold per run | 972 | 950 | -2.3% | None (under 20%) |
| Room Embers per act | 43 | 42.0 / 42.5 / 43.4 | -0.5% | None |
| Merchant visits per run | 3 | 1.1 | -63% | Recorded; leftover gold raises `E_gold` from 18 to about 35 on a win (+7% Embers), within tolerance |
| Relics per run | 10 to 11 | about 8 | -25% | Rare pity step raised from 2 to 4 (`weapons-and-relics.md`), P(non-merchant Rare) about 35% to 45% |

Recorded in `run-economy.md` § Check against real node frequencies and `meta-progression.md` Formulas.

## 5. ID audit

Added to the `dialogue-and-story.md` flag list: `mara_wager_told` (new, replaces "beat M4 seen" as the Founder's Stake unlock), `ratcatcher_freed`, `ratcatcher_left`, `brenna_brother_seen`, `ysolde_token`, `ysolde_truth_clues`, `tobin_verses`, `lore.*` (`house_ledger`, `edric_journal`), `event_seen.*`, `stats.*`, `last_run.debt_outcome`. The `background` values (`dockhand`, `travelling_player`) did not match `meta-progression.md`; replaced with its 8 ids.

Enemies: all ids used exist in `enemies.md`. `run-economy.md` gold tiers gained `cinder_guest`, `hollow_cantor`, `lantern_keeper`. Events: all ten Tale ids now exist. Tales: all ids match. Perks: none of the six docs references a perk id.

**Needs a change in a doc I do not own:**

1. `game-data.md`: register `relic {id}`, `rounds`, `pool_tag`, transform `dc_min`, the three Tale conditions and the 12 new relic effect keys.
2. `rooms-and-floors.md`: needs a `brewer_collapse` fight tag (fixed 2 waves) and an `ember` start_fight tag; it cites `run-map.md` F6 for "3 Fight rooms per act", but `run-map.md` has no F6 (random route gives about 3.2).
3. `enemies.md`: Frost Nova freeze is 1.2 s in Core Rule 4 but 1.5 s (elites 0.75 s) in `weapons-and-relics.md`; "the heavy's 88 px box" does not match any weapon hitbox (Shortsword is now 64 x 44 px).
4. `run-map.md`: Hal's Lantern raises the act-transition heal to 40%; `run-map.md` F5 should mention the relic override.
5. `tavern-hub.md`: Fortune Roll formula must add F (0 to 2) from Ysolde's Blessing and say how it combines with the pity bonus; the Ledger's Founder's Stake unlock now reads `mara_wager_told`.
6. `dialogue-and-story.md` beat M4 row (mine, not edited for budget): should list `sets: mara_wager_told`; the flag row already documents it.
7. Registry (`design/registry/entities.yaml`, other agent): add the 8 Tale relics, Cask of Healing Ale, E15 and T1 to T10.

## 6. Scale (R15)

`weapons-and-relics.md`: hitboxes, lunges (300, 400 px/s), Warhammer shockwave 128 px and run speed 270 px/s, Pogo bounce 600 px/s, Snake Eyes 96 px, Firebolt 600 px/s and 640 px range, Frost Nova 128 px, Blink 192 px. `run-economy.md`: Firepot 320 px arc and 96 px radius. Times unchanged.

## Open questions for the owner

1. Hal's Lantern arrives with one act left and is worth about 80 gold-equivalent; buff it or accept it as a story reward?
2. Should `run-map.md` guarantee a reachable Merchant on every path (random routes meet 1.1 per run)?
3. Firebolt's doubled range equals the screen width; confirm in a feel pass.
4. Ysolde's Blessing prices (100 / 200) and gates are my call; confirm they fit Ysolde's story role.
5. Is a Rare pity step of 4 the right fix for fewer relics, or should Elite and Treasure weights rise instead?
6. Renewable Ember sink after about run 21 is still open (`meta-progression.md`).
