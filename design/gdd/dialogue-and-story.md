# Dialogue and Story Flags

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Home between nights; The dice tell the story

## Summary

The story bible in brief, every patron's arc as beats keyed to story flags, the rules that pick which line a patron says, the JSON format those lines live in, and a starter script of 53 lines.

> **Quick reference**: Layer: `Core` · Priority: `MVP` · Key deps: `Game Data, Save and Settings, Tavern Hub, Tales`

## Overview

Last Orders tells its story between runs, in the Hollow Flagon. Every patron owns a pool of lines in `data/dialogue/<speaker>.json`. When the Newcomer talks to a patron, the dialogue system filters the pool by story flags (what has happened across all nights), ranks what is left by tier (story beat, then reaction to the last run, then Tale-specific, then idle), and plays the best line. Non-repeatable lines play once ever. Flags are written by gameplay systems (deaths, bosses, Tales, hands won) and persisted in `user://save.json`, so losing a run still moves the story forward.

## Player Fantasy

You come up the cellar stairs bruised and gold-less, and the room has noticed. Mara has an opinion about what killed you. Tobin has already written it down. Pip has told everyone. The patrons are warm, a little teasing, and quietly strange: they have been here a very long time. The player should feel remembered (Relatedness, Self-Determination Theory) and curious: every visit holds one new thing worth walking over to hear.

## Detailed Design

### Story bible in brief

**Premise.** The Hollow Flagon is the last tavern before the old road ends. Beneath it lies the Undercroft: the Cellars, the Drowned Cistern and the Croupier's Vault. Sixty years ago the founder, Edric Vell, won the building from the Croupier in a game of dice, then lost the rematch. Since that night the Flagon has replayed one night on repeat. The clock above the bar reads a minute to midnight, the rain never stops, and at last orders the cellar door opens. Anyone who dies below wakes at the bar as the bell rings. Inside the Flagon nobody ages; outside, the world went on without it.

**The Newcomer** (the player) walked in out of the rain for one drink and is now part of the night. The Newcomer never speaks on screen; patrons talk to them and about them.

**The Croupier** is a spirit of chance that once ran the building as a gambling house. It is never seen in the tavern. It is bound by four House Rules, which are the world's hard limits:

1. The House must give odds. It cannot refuse a fair wager, and every game it offers must be winnable.
2. The House must show its tells. Nothing it sends can strike without warning (this is why every enemy telegraphs; Pillar 1 is also a law of the world).
3. The House keeps every stake until it is won back, hand by hand.
4. The House cannot cross the cellar door upward. The tavern is the one place it cannot touch, only listen to.

**The wager.** Edric won the deed. The House invoked its right to one rematch. Edric staked "the night" (the right to call time and close) and lost. What Mara has never admitted: to keep the deed, Edric also staked "everyone under my roof at last orders". That is why the patrons are bound, and why anyone who walks in at last orders joins them. That same night Tobin bet his singing voice on Edric and lost it.

**The loop.** One run is one night. The Newcomer descends through the cellar door, fights through three acts, and either dies (wakes at the bar, bell ringing) or beats the Croupier's Champion in the Vault. Embers and story flags survive every night; gold, weapon, relics and level do not (see `meta-progression.md`).

**The three won hands.** Under House Rule 3, a stake is won back three hands at a time. Each victorious run wins one hand (`hands_won` +1, maximum 3) and visibly changes the tavern:

| Hand | Flag | What the Newcomer wins back | Tavern change |
| --- | --- | --- | --- |
| First | `hands_won = 1` | Tobin's first verse | The rain on the windows eases to a drizzle |
| Second | `hands_won = 2` | Tobin's second verse; the clock starts | The clock ticks past midnight for the first time in sixty years |
| Third | `hands_won = 3` | The vault key; Tobin's third verse | Grey pre-dawn light at the window edges; the cellar door bears the Croupier's card |

**The Final Hand.** On any run that starts with `hands_won = 3`, the Vault holds the Croupier's Champion and then, beyond it, the Croupier itself at its table (the duel is specified in `enemies.md`). Losing the Final Hand is an ordinary death; the player may try again on any later run. Two patron flags give small Final Hand assists, requested of `enemies.md`: `pip_ally` (Pip's warning chime plays 0.3 s before each Croupier special, on top of its normal tell) and `ysolde_truth` (the Newcomer starts the duel with +1 Luck token, capped at 3).

**Endings.** Winning the Final Hand (`final_hand_won = true`) plays the base ending, "Last Orders": Mara calls time, the bell rings once and stops, and dawn comes through the door. Then one epilogue vignette per patron, chosen by their flag:

| Patron | Flag resolved | Vignette if resolved | Vignette if not |
| --- | --- | --- | --- |
| Tobin | always (three verses won) | He sings the whole song, out loud, badly and happily | (not applicable) |
| Mara | `mara_truth` | She turns the door sign to "Closed" and burns Edric's deed in the hearth | She polishes one glass and does not look at the door |
| Brenna | `brenna_brother_found` | Hal and Brenna bank the forge together | Brenna's hammer rings alone; she leaves the lantern lit |
| Ysolde | `ysolde_truth` | She leaves her dice on the table and walks out into daylight | Her table is simply empty; nobody saw her leave |
| Pip | `pip_ally` | Pip measures himself against the door frame: he has grown a hair | Pip sweeps up, humming, and does not notice the sun |

If all four optional flags are set, the title card reads "Full House" and a final scene shows every patron at breakfast. After an ending the save is marked `ending_seen`; post-game play is an open question.

### Patron arcs (beats tied to flags)

Each beat is a story-tier line (or short chain) that fires when its flags first become true. Line ids refer to the starter script below or to lines the writer adds in the same file.

**Mara Vell, barkeep.** Dry, warm, guarded. Arc: from "it's just a bad night" to admitting her grandfather's stake.

| Beat | Condition | Content |
| --- | --- | --- |
| M1 | `runs_started == 0` | Welcome; first drink; asks who you were (Background choice) |
| M2 | `deaths_total == 1` | Finds you at the bar; "everybody does it the first time" |
| M3 | Act 1 boss beaten once | Mentions her grandfather swore nobody would pass the Warden |
| M4 | `hands_won >= 1` | Admits she knows the wager; names Edric Vell |
| M5 | `tale_completed.founders_stake >= 1` | Confesses the second stake (sets `mara_truth`) |

**Old Tobin, bard.** Speaks in a hoarse whisper; cannot sing. Arc: voice returns verse by verse; reveals the Ledger of Tales is the written record of the wager, one Tale per night it remembers.

| Beat | Condition | Content |
| --- | --- | --- |
| T1 | `runs_started == 0` | Introduces the Ledger; offers the first Tale |
| T2 | `deaths_total == 1` | Writes the Newcomer into the Ledger |
| T3 | `hands_won == 1` | First sung note in sixty years (his run tales become half-sung) |
| T4 | `hands_won == 2` | Explains the Ledger is the wager's record; his bet on Edric |
| T5 | `hands_won == 3` | Full voice; warns that the Final Hand is played at the House's own table |

**Brenna Coalhand, smith.** Blunt, practical, soft only about her brother. Arc: recognises the borrowed Shortsword as Hal's work, gathers clues, finds him bound as the Lantern-Keeper of the cistern.

| Beat | Condition | Content |
| --- | --- | --- |
| B1 | `runs_started == 0` | Spots the Coalhand mark on the borrowed sword |
| B2 | `brenna_clues == 1` | The lantern in the cistern (from The Missing Brewer) |
| B3 | `brenna_clues == 2` | Hal's hammer song in the choir (from The Drowned Choir) |
| B4 | Tale `coalhand_lantern` unlocked | Asks the Newcomer to bring him home |
| B5 | `brenna_brother_found` | Hal sits by the forge (ambient, 2 lines of his own) |

**Sister Ysolde, dice-reader.** Calm, kind, unsettling. Arc: hints she knows the House's hand, then reveals she was its dealer and has been loading the Fortune dice in the Newcomer's favour (the pity rule is her doing).

| Beat | Condition | Content |
| --- | --- | --- |
| Y1 | `runs_started == 0` | Explains the Fortune Roll |
| Y2 | `pity_triggered_total >= 1` | "The dice owed you. I keep the account." |
| Y3 | `deaths_by_enemy.dice_imp >= 1` | "Those little ones were mine, once." |
| Y4 | `hands_won >= 2` | Tale `dealers_shadow` unlocks; she asks you not to follow her shadow |
| Y5 | `ysolde_truth` | Admits she dealt for the House and now cheats it, gently |

**Pip, pot-boy.** Cheeky, quick, oddly old for a boy. Arc: gossip, then the Croupier's tells, then an ally.

| Beat | Condition | Content |
| --- | --- | --- |
| P1 | `runs_started == 0` | Sales pitch for tonight's one item |
| P2 | `deaths_total >= 5` | The Croupier blinks before it cheats; only Pip sees it |
| P3 | `hands_won >= 1` and `pip_talks >= 8` | Asks to be counted in; sets `pip_ally` |

### Story flags (canonical list)

Flags live flat in `save.json` under `"flags"` with dotted keys. A missing flag reads as `0`, `false` or `""`.

| Flag | Type | Written by | Meaning |
| --- | --- | --- | --- |
| `runs_started` | int | Tavern Hub (cellar door) | Runs begun |
| `deaths_total` | int | Run end | Deaths across all nights |
| `deaths_by_enemy.<enemy_id>` | int | Run end | Deaths to each enemy id from `enemies.md` |
| `bosses_beaten.<boss_id>` | int | Combat | Kills of each boss |
| `act_reached_max` | int 1 to 3 | Run Map | Deepest act entered |
| `hands_won` | int 0 to 3 | Run end (Champion beaten) | Hands won back |
| `final_hand_won` | bool | Run end | The Croupier beaten |
| `tale_completed.<tale_id>` | int | Tales | Times each Tale was completed |
| `brenna_clues` | int 0 to 2 | Tales | Clues to Hal's whereabouts |
| `brenna_brother_found`, `ysolde_truth`, `mara_truth`, `pip_ally` | bool | Tales / Dialogue | Patron threads resolved |
| `pity_triggered_total` | int | Fortune Roll | Times the +5 pity bonus applied |
| `pip_talks` | int | Dialogue | Times the player has talked to Pip |
| `mara_wager_told` | bool | Dialogue (Mara's beat M4, `sets`) | Mara has named Edric's wager; unlocks The Founder's Stake (`tales.md`) |
| `background` | string | Tavern Hub | One of the 8 background ids in `meta-progression.md`: `brawler`, `cutpurse`, `hedge_scholar`, `silver_tongue`, `deserter`, `card_sharp`, `lapsed_acolyte`, `debtor` |
| `last_run.result`, `.killer`, `.act`, `.tale`, `.tale_completed`, `.weapon`, `.gold_lost`, `.pity_applied`, `.debt_outcome` | mixed | Run end, Fortune Roll, Tales | Overwritten at every run end (`pity_applied` at the Fortune Roll; `debt_outcome` is `settled` or `fought`, written only after A Debt Called In) |
| `ratcatcher_freed`, `ratcatcher_left` | bool | Events (E4) | The rat-catcher's fate; Pip reacts |
| `brenna_brother_seen` | bool | Events (E12, T7) | The Newcomer has seen Hal's mark; Brenna reacts (clue only, never resolves her thread) |
| `ysolde_token` | bool | Events (E13) | The Newcomer carries Ysolde's sigil token |
| `ysolde_truth_clues` | int | Events (E13) | Clues to Ysolde's past (flavour lines; `ysolde_truth` itself comes only from The Dealer's Shadow) |
| `tobin_verses` | int | Events (E14) | Scraps of Tobin's lost verse found below (flavour; his voice returns through `hands_won`) |
| `lore.<key>` | bool | Events | Lore found: `lore.house_ledger` (E9), `lore.edric_journal` (T9) |
| `event_seen.<event_id>` | int | Events | Times each event has resolved; drives the unseen-event weight |
| `stats.<key>` | int | Save and Settings (lifetime stats) | Read as conditions: `stats.crits_total`, `stats.spells_cast`, `stats.luck_spent` (`meta-progression.md`) |
| `ending_seen` | bool | Ending | An ending has played |

Run-scoped keys (`run.tale_progress.*`, `run.tale_completed`) live in the run save, not here, and never trigger lines directly.

### Dialogue system rules

1. **Pools.** One file per speaker. Every line has a tier: `story` (4), `reaction` (3, about the last run), `tale` (2, about the last run's Tale), `idle` (1).
2. **Eligibility.** A line is eligible when every condition is true, and either it is unseen or it is `repeatable` and has not played in the last `repeat_cooldown_visits` visits to that patron.
3. **Priority.** The highest tier with an eligible line wins: story beat > reaction to last run > Tale-specific > idle. Within a tier, the line with most conditions (most specific) wins; ties are broken by weighted random.
4. **Pacing.** A patron gives at most `max_headlines_per_visit` (1) non-idle line per tavern visit. Later talks in the same visit draw from idle only. A "visit" is the time between two runs.
5. **Chains.** A line may name a `next` line, which plays immediately in the same conversation regardless of pacing (used for multi-line beats and service menus).
6. **Seen.** A line is marked seen when its last character is revealed or the player skips it. Seen ids persist in `save.json` under `"dialogue_seen"`.
7. **Effects.** A line may set flags when it is marked seen (`sets`). Only story-tier lines may set patron-thread flags.
8. **Variables.** Text may contain `{killer_name}`, `{tale_name}`, `{weapon_name}`, `{act_name}`, `{gold_lost}`, `{background_name}` and `{hands_won}`, filled from flags and display names in game data.
9. **No branching conversation.** The Newcomer is silent. Choices exist only in service menus (Background, Tale, Fortune Roll, forge, Pip's item) and are owned by `tavern-hub.md`.
10. **Fresh-line marker.** A patron with an eligible unseen non-idle line shows a small candle icon above their head (see `hud-and-menus.md`).

### Dialogue data format (JSON)

File: `res://data/dialogue/<speaker>.json` (speakers: `mara`, `tobin`, `brenna`, `ysolde`, `pip`, `hal`, `bosses`). Validated at load by `game-data.md`.

```json
{
  "speaker": "mara",
  "display_name": "Mara Vell",
  "lines": [
    {
      "id": "mara_first_death",
      "tier": "story",
      "conditions": [ { "flag": "deaths_total", "op": "==", "value": 1 } ],
      "weight": 1,
      "repeatable": false,
      "mood": "wry",
      "text": "There you are. Bell rang, and there you were, face down by the taps.",
      "sets": [],
      "next": null
    }
  ]
}
```

Condition ops: `==`, `!=`, `>=`, `<=`, `>`, `<`. A condition object `{ "any": [ ... ] }` is true if any child is true; the outer list is AND. `mood` selects the portrait (`neutral`, `warm`, `wry`, `sad`, `uneasy`). `sets` entries use `{ "flag", "op": "set" | "add", "value" }`.

### Starter script (draft for the writer's pass)

Tier codes: S story, R reaction, T Tale, I idle (repeatable). Tale lines (T) also require `last_run.tale == <tale_id>` and `last_run.tale_completed == true`; the table lists only the Tale id. Act 1 boss means `any(bosses_beaten.cellar_warden >= 1, bosses_beaten.rat_king >= 1)`, first time.

**Mara**

| id | Tier, condition | Line |
| --- | --- | --- |
| mara_first_visit | S, `runs_started == 0` | "Sit, you're dripping on my floor. First one's on the house. So's the last one, as it happens. It's always last orders here." |
| mara_first_death | S, `deaths_total == 1` | "There you are. Bell rang, and there you were, face down by the taps. Don't fret. Everybody does it the first time." |
| mara_act1_boss | S, Act 1 boss | "You got past the Warden's door? My grandfather swore nobody would. Mind you, he swore a lot of things." |
| mara_tale_brewer | T, `missing_brewer` | "Wendel's back on his own stool, sober as a stone. He says you carried him. He also says you sang. Did you sing?" |
| mara_tale_rats | T, `rat_court` | "A crown? Off a rat? Put it on the shelf by the pickled eggs. Nobody will notice." |
| mara_tale_choir | T, `drowned_choir` | "The singing's stopped coming up the drains. I'd got used to it. Like a draught you miss in summer." |
| mara_tale_debt | T, `debt_called_in` | "Whose debt was it, then? No, don't tell me. In this house it's always somebody's grandfather's." |
| mara_tale_wedding | T, `ember_wedding` | "A wedding, down there? Bring them up and I'll do the cake. I've been saving a candle for sixty years." |
| mara_idle_clock | I | "Clock says a minute to midnight. It's said that for sixty years. I stopped winding it; it doesn't seem to mind." |
| mara_idle_boots | I | "Wipe your boots. The cellar comes up with you otherwise." |

**Old Tobin**

| id | Tier, condition | Line |
| --- | --- | --- |
| tobin_first_visit | S, `runs_started == 0` | "(a whisper like a page turning) Pull up a stool. I can't sing you a tale tonight, but I can lend you one. Pick from the Ledger." |
| tobin_first_death | S, `deaths_total == 1` | "I've written you in. Only a line, mind. 'Went down brave, came up surprised.' Everyone's first line is short." |
| tobin_act1_boss | S, Act 1 boss | "The Cellars are done, then? Real ink for that one, not the watered stuff." |
| tobin_first_hand | S, `hands_won == 1` | "(clearer, cracked) Listen. Listen! That was a note. That was mine." |
| tobin_tale_brewer | T, `missing_brewer` | "The brewer's tale has a happy last page. Do you know how rare those are in this book? I counted. Eleven." |
| tobin_tale_rats | T, `rat_court` | "Long live the king, they say. Not that long, as it turns out. I'll make the rhyme work." |
| tobin_tale_choir | T, `drowned_choir` | "They were singing my song down there. The one I lost. Like a choir that learned it through a wall." |
| tobin_tale_debt | T, `debt_called_in` | "A debt paid is a short tale. A debt fought is a long one. I prefer long ones; they keep the fire lit." |
| tobin_tale_wedding | T, `ember_wedding` | "I wrote their vows in the margin. Someone ought to keep them, after all this time." |
| tobin_idle_book | I | "Every tale in here is one night. The book never gets any thicker. Think about that, and then don't." |
| tobin_idle_hearth | I | "Mind the hearth. It's the only thing in this room that's honest about being hungry." |

**Brenna Coalhand**

| id | Tier, condition | Line |
| --- | --- | --- |
| brenna_first_visit | S, `runs_started == 0` | "That sword. Turn it over. Coalhand mark on the tang. Mara lent you that? Hm. Bring it back in one piece." |
| brenna_first_death | S, `deaths_total == 1` | "Dropped it down there, didn't you. Doesn't matter. It always turns up behind the bar again. Same nick in the edge." |
| brenna_act1_boss | S, Act 1 boss | "Warden's down? Then the cistern's next. Hal used to say that's where the real work starts. He said that about everything." |
| brenna_tale_brewer | T, `missing_brewer` | "Wendel says there's a lantern burning in the cistern. Nobody but a smith keeps a flame alive that long." |
| brenna_tale_rats | T, `rat_court` | "Rats with a crown and a court. I'll forge you something that doesn't bow." |
| brenna_tale_choir | T, `drowned_choir` | "One of the voices down there was humming a hammer song. Two beats and a rest. My dad's song. Hal's song." |
| brenna_tale_debt | T, `debt_called_in` | "The Collector's chain. Did you see the links? Hand-forged. Somebody down there knows the trade." |
| brenna_tale_wedding | T, `ember_wedding` | "Rings from cellar iron. I could do that. I'd want paying in Embers, mind; love doesn't heat a forge." |
| brenna_idle_sparks | I | "Stand back from the anvil. Sparks don't care who you are." |
| brenna_idle_embers | I | "Embers you bring up burn warmer than the ones I make. Don't ask me why. I've stopped asking." |

**Sister Ysolde**

| id | Tier, condition | Line |
| --- | --- | --- |
| ysolde_first_visit | S, `runs_started == 0` | "Sit. One die, one throw, before you go down. It doesn't decide the night. It tells the night you're coming." |
| ysolde_first_death | S, `deaths_total == 1` | "You died anyway. The dice are honest. They only ever promised a number." |
| ysolde_act1_boss | S, Act 1 boss | "The Warden's fallen? Then the House has noticed you. Don't look so pleased. Noticing isn't liking." |
| ysolde_pity | R, `last_run.pity_applied == true` | "The dice owed you. I keep the account. Don't thank me; thank the arithmetic." |
| ysolde_tale_brewer | T, `missing_brewer` | "The brewer rolled a one at dusk and you rolled him a twenty. That's how luck moves here: hand to hand." |
| ysolde_tale_rats | T, `rat_court` | "Rats keep a court because someone taught them what a court is. Ask yourself who." |
| ysolde_tale_choir | T, `drowned_choir` | "They sing in the House's key. I know it. I hummed it once, for someone I'd rather not name." |
| ysolde_tale_debt | T, `debt_called_in` | "Every debt down there is written in the same hand. I'd know it anywhere. I used to sit across from it." |
| ysolde_tale_wedding | T, `ember_wedding` | "A bride who wagered her ring and lost. The House always takes the jewellery first." |
| ysolde_idle_blow | I | "Blow on them if you like. They don't mind. They don't listen, either." |
| ysolde_idle_faces | I | "Twenty faces, and every one of them is telling the truth." |

**Pip**

| id | Tier, condition | Line |
| --- | --- | --- |
| pip_first_visit | S, `runs_started == 0` | "New face! Good. The old ones never buy anything. I've one thing for sale tonight and it's the best thing I've got." |
| pip_first_death | S, `deaths_total == 1` | "Heard the bell. Heard you hit the floor, too. Proper thump. Mara made me mop round you." |
| pip_act1_boss | S, Act 1 boss | "You beat the Warden! I told everyone you would. I also told everyone you wouldn't, but quieter." |
| pip_gossip_killer | R, `last_run.result == "death"`, repeatable | "Everyone's saying {killer_name} got you. Well. I'm saying it. Everyone's listening." |
| pip_tale_brewer | T, `missing_brewer` | "Wendel owes me six pennies. Says he'll pay when the night ends. That's what they all say." |
| pip_tale_rats | T, `rat_court` | "Did the Rat King have a little cape? Tell me he had a little cape." |
| pip_tale_choir | T, `drowned_choir` | "I hear them through the floor at night. Well. At *the* night. There's only the one." |
| pip_tale_debt | T, `debt_called_in` | "The Collector came up the stairs once. Stood by the cellar door, tapping his book. I gave him a pickled egg and he left. True story." |
| pip_tale_wedding | T, `ember_wedding` | "I've never been to a wedding. Was there pie? Mara says it's always pie at weddings." |
| pip_idle_kegs | I | "Kegs to the bar, bar to the kegs. Kegs never empty, mind. Funny, that." |
| pip_idle_age | I | "How old am I? Old enough to carry a keg. Don't ask Mara. She goes quiet." |

### States and Transitions

`Idle` (patron ambient) > `Prompt` (player within range) > `Speaking` (line typing out, 40 characters per second) > `Waiting` (line complete, awaiting advance) > `Chained` (next line) or `ServiceMenu` (for service patrons) or `Closed` (back to `Prompt`). Skipping during `Speaking` completes the line; during `Waiting` advances.

### Interactions with Other Systems

Reads flags from Save; reads display names from Game Data; Tales and Run end write flags; Tavern Hub opens conversations and service menus; HUD and Menus draws the dialogue box, portraits and the candle marker.

## Formulas

**Line selection.** For speaker *p* on talk *k* of this visit:

`E = { l in pool(p) : all(cond(l)) and (not seen(l) or (repeatable(l) and visits_since(l) >= C)) }`

If `headlines_given(p) >= H`, remove every non-idle line from *E*. Let `t* = max tier(l)` over *E*, then `S = { l in E : tier(l) = t* and n_cond(l) = max n_cond }`. Pick from *S* with `P(l) = w(l) / sum(w in S)`.

| Variable | Meaning | Range |
| --- | --- | --- |
| C | `repeat_cooldown_visits` | 1 to 5 (default 3) |
| H | `max_headlines_per_visit` | 1 to 2 (default 1) |
| n_cond | Number of top-level conditions | 0 to 6 |
| w | Line weight | 1 to 10 (default 1) |

*Worked example.* After a first death to a Rat Swarm on The Rat Court's Wager (not completed), Pip's eligible lines are `pip_first_death` (S, 1 condition), `pip_gossip_killer` (R) and two idles. Tier 4 wins: Pip says `pip_first_death`; H is now spent, so talking again gives an idle line, chosen 50/50 by weight 1 each.

**Fallback guarantee.** If *E* is empty (all idles on cooldown), the idle line with the largest `visits_since` plays.

## Edge Cases

- **Two story beats eligible at once** (for example first death and Act 1 boss in the same flag state): the one with more conditions plays; the other waits for the next visit, still eligible.
- **A beat whose window passed** (`deaths_total == 1` but the player went straight down without talking): `==` lines are missed forever. Writers must use `>=` with a `seen` check for beats that must not be missed; `==` is for jokes only. `mara_first_death`, `tobin_first_death` and similar must be authored as `deaths_total >= 1` in data; the table shows intent.
- **Variable with no value** (`{killer_name}` after a victory): lines with variables must have a condition guaranteeing the value; the loader rejects lines whose variables are not guaranteed by a listed condition (see `game-data.md`).
- **Victory run**: `last_run.killer` is `""`; reaction lines about deaths are ineligible.
- **Save from an older build lacking a flag**: reads as default, so beats replay correctly once.
- **Final Hand won**: tavern dialogue switches to the `ending` pool only (post-game, open question).
- **Hal before he is found**: `hal.json` lines all require `brenna_brother_found`, so he never speaks early.

## Dependencies

| System | Direction | Contract |
| --- | --- | --- |
| `game-data.md` | depends on | Loads and validates `data/dialogue/*.json`, display names |
| `save-and-settings.md` | depends on | Persists `flags` and `dialogue_seen` in `user://save.json` |
| `tavern-hub.md` | depended on by | Opens conversations, owns service menus and positions |
| `tales.md` | depended on by, and writes | Sets `tale_completed.*`, `brenna_clues`, thread flags; owns Tale reaction ids |
| `enemies.md` | writes | Enemy and boss ids for `deaths_by_enemy.*`, `bosses_beaten.*`; Final Hand assists |
| `meta-progression.md` | reads | `hands_won` and endings gate unlocks |
| `d20-resolution.md` | depends on | Fortune Roll die; the pity flags `last_run.pity_applied` and `pity_triggered_total` are written by the Fortune Roll in `tavern-hub.md` |
| `run-map.md` | writes | `act_reached_max`, `last_run.act` |
| `hud-and-menus.md` | depended on by | Dialogue box, portraits, candle marker |

## Tuning Knobs

All in `data/balance.json` under `"dialogue"`.

| Knob | Default | Safe range | Effect |
| --- | --- | --- | --- |
| `repeat_cooldown_visits` | 3 | 1 to 5 | Higher: idles repeat less, more chance of fallback |
| `max_headlines_per_visit` | 1 | 1 to 2 | Higher: story moves faster, tavern runs dry sooner |
| `text_speed_cps` | 40 | 20 to 80 | Typing speed of lines |
| `pip_ally_talks` | 8 | 5 to 15 | Talks with Pip needed for P3 |

## Visual/Audio Requirements

Portraits: 5 moods per patron, 96 by 96 px. Each patron has a voice blip (pitch-varied syllable sound per 3 characters). Tobin's blip is breathy until `hands_won >= 1`, then gains pitch. Story-tier lines play a soft bell chime on open.

## Game Feel

Lines are short (under 140 characters) so a talk is 3 to 5 seconds. The candle marker should make the player want to walk over, never feel like a chore list.

## UI Requirements

Bottom-third dialogue box, portrait left, name plate, advance glyph matching the active input device. Fully skippable; never auto-advances. See `hud-and-menus.md`.

## Cross-References

`game-concept.md` (Story), `tales.md`, `tavern-hub.md`, `enemies.md` (Final Hand), `meta-progression.md`.

## Acceptance Criteria

1. With a fresh save, talking to each of the 5 patrons plays their `*_first_visit` line.
2. After the first death, Mara's first talk plays `mara_first_death`; her second talk in the same visit plays an idle line.
3. A non-repeatable line never plays twice across 20 consecutive visits (automated test over `dialogue_seen`).
4. A repeatable idle line does not repeat within 3 visits to the same patron when another idle is eligible.
5. Given flags satisfying a story line and a reaction line, the story line plays (unit test of the selector).
6. A line with an unknown op, unknown flag type or unguaranteed variable fails data validation at load with the line id in the error.
7. `dialogue_seen` and all flags survive quitting and relaunching.
8. The candle marker shows over a patron if and only if they have an eligible unseen non-idle line (checked on 10 scripted flag states).
9. Completing The Missing Brewer, then returning, makes all five `*_tale_brewer` lines eligible.
10. Winning the Final Hand with all four thread flags set shows the "Full House" title card.

## Open Questions

- Post-game after the ending: daylight tavern with endless nights, or credits and a new save? (Owner: creative-director.)
- Localisation: move `text` to string keys before Alpha?
- Should Hal get a full line pool after he is found, or stay near-silent?
