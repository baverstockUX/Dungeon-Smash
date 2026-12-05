# Game Concept: Last Orders

*Created: 2026-12-05*
*Status: Draft (proposed by Claude from Christian's direction; awaiting his review)*

> Source of truth for Christian's own words is `design/game-brief.md` ("In your words").
> Anything here that he did not say is a proposal and can change.

---

## Elevator Pitch

> It's a side-on action roguelite where you fight, leap and roll the dice through a
> cursed cellar-dungeon beneath a tavern, one night at a time, to break the wager
> that traps everyone in the Hollow Flagon at last orders.

---

## Core Identity

| Aspect | Detail |
| ---- | ---- |
| **Genre** | Side-scrolling action roguelite: platformer and action RPG, with branching-map run structure |
| **Platform** | PC and browser first (keyboard, gamepad, touch); console later if it earns it |
| **Target Audience** | Players who enjoy action roguelites with a story that unfolds across runs |
| **Player Count** | Single player |
| **Session Length** | One run 25 to 40 minutes; a tavern visit 2 to 5 minutes |
| **Monetization** | None yet (goal: hobby, guessed) |
| **Estimated Scope** | Large as a full release; this build targets a complete first act loop plus two shorter acts |
| **Comparable Titles** | Hades (story told across deaths, a home between runs), Slay the Spire (branching map, relics, choices between fights), Dead Cells (side-on action roguelite). Sales not researched |

---

## Core Fantasy

You are a nobody with a borrowed sword who walks down the cellar stairs when the
last-orders bell rings, and over many nights becomes the legend the tavern sings
about. Every night the dice decide what the dungeon throws at you; your skill
decides whether you walk back up the stairs.

---

## Unique Hook

It's like Hades, **and also** the whole dungeon runs on a d20: every swing can crit
or fumble, every event is a skill check you can stack the odds on, and every night
begins with a Fortune Roll at the tavern's dice table that reshapes the run.

---

## Story

### The premise

The Hollow Flagon is the last tavern before the old road ends. Beneath it lies the
Undercroft: cellars, a drowned cistern and, at the bottom, a sealed vault. Long ago
the tavern's founder won the building in a wager with **the Croupier**, a spirit of
chance, and lost the rematch. The price: every night at last orders the cellar door
opens, and the night never truly ends. Patrons who die below wake at the bar as the
bell rings again.

The player is **the Newcomer**, an adventurer who wandered in for one drink and is now
caught in the loop. Each run is one night. Reaching the vault and beating the
Croupier's champion wins a single hand of the Croupier's game; winning enough hands
over many nights breaks the wager.

### The patrons (the tavern cast)

| Character | Role in the tavern | Story thread |
| --- | --- | --- |
| **Mara Vell, the barkeep** | Runs the Flagon; gives the night's first line | Founder's granddaughter; knows more about the wager than she admits |
| **Old Tobin, the bard** | Turns each run into a tale; keeps the Ledger of Tales | Lost his voice to the Croupier; regains verses as you win hands |
| **Brenna Coalhand, the smith** | Forge: upgrades weapons between runs | Her brother walked into the cellar years ago and never returned |
| **Sister Ysolde, the dice-reader** | Runs the Fortune Roll table | Serves the Croupier, or spies on it; her loyalty is a mystery |
| **Pip, the pot-boy** | Sells odds and ends; runs errands | Can see the Croupier's tells; becomes an ally |

Each patron has a pool of lines keyed to what happened (how you died, who killed you,
what you carried, which tale you drew). New lines unlock as story flags change, so
every visit to the tavern says something new.

### Variations per run: the Tales

At the start of each night the player draws one **Tale** from Tobin's ledger. A Tale
changes the run's story and rules, for example:

| Tale | Story beat | Run change |
| --- | --- | --- |
| The Missing Brewer | A brewer went below at dusk | Rescue event on floor 2; reward: a cask of healing ale |
| The Rat Court's Wager | The cellar rats crowned a king | Extra rat swarms; the act 1 boss is the Rat King |
| The Drowned Choir | Singing from the cistern | Act 2 events become songs (Wits checks); new elite |
| A Debt Called In | Someone owes the Croupier | Start with gold; a debt collector elite hunts you |
| The Ember Wedding | A wedding party lost below | Fire-themed rooms; reward: a unique relic |

Tales also alter the act bosses' opening lines and the patrons' reactions afterwards.

### Endings

Win three hands (three successful runs) to reach the **Final Hand**, a duel with the
Croupier itself. Variant endings depend on which patrons you have helped (Brenna's
brother found, Ysolde's loyalty revealed).

---

## Player Experience Analysis (MDA Framework)

### Target Aesthetics (What the player FEELS)

1. **Challenge**: crisp, readable fights that reward reading tells.
2. **Narrative**: a story that moves forward even when you lose.
3. **Fantasy**: growing from nobody to legend within a night.
4. **Discovery**: new Tales, events and lines each run.

### Key Dynamics (Emergent player behaviors)

- Choosing a path on the floor map to chase a relic, a shop or a safer route.
- Building around a weapon, perks and relics found that night.
- Gambling on d20 checks: spending resources to raise the odds, or risking it.
- Coming back to the tavern eager to hear what the patrons say about the last run.

### Core Mechanics (Systems we build)

1. Side-on movement and real-time melee combat (proven in the feel prototype).
2. d20 resolution: crits and fumbles per swing, skill checks in events, saving throws against hazards.
3. Branching floor maps with node types: fight, elite, event, merchant, hearth (rest), treasure, boss.
4. Run build: weapons, relics, perks on level-up, spells.
5. Tavern hub: walkable, with patrons, forge, dice table, Tale ledger and notice board.
6. Story flags and reactive dialogue.
7. Meta progression: Embers (permanent currency) spent at the forge and the bar.

---

## Player Motivation Profile

### Primary Psychological Needs Served

- **Competence**: skill-based combat with visible improvement.
- **Autonomy**: map routes, build choices, which risks to roll on.
- **Relatedness**: a cast of patrons who remember you.

### Player Type Appeal (Bartle Taxonomy)

- **Achievers**: wins, unlocks, harder Tales.
- **Explorers**: secret rooms, rare events, lore in the Ledger.
- Socialisers and killers: limited appeal (single player).

### Flow State Design

Each act ramps from simple fights to elites and a boss. The tavern is the rest beat
between runs. Losing is never a dead end: each death advances a story thread.

---

## Core Loop

### Moment-to-Moment (30 seconds)

Move, jump, read an enemy's tell, roll or strike, watch the d20 decide a crit.

### Short-Term (5-15 minutes)

Clear a room, pick the next node on the floor map, resolve an event's skill check,
level up and choose a perk, reach the act boss.

### Session-Level (30-120 minutes)

Tavern visit, draw a Tale, Fortune Roll, descend through three acts, win or die,
return to the tavern for new dialogue and upgrades.

### Long-Term Progression

Embers buy permanent upgrades; story threads advance; Tales and weapons unlock; three
won hands open the Final Hand.

### Retention Hooks

- New patron lines every visit.
- An unread Tale in the ledger.
- A weapon upgrade one Ember away.

---

## Game Pillars

### Pillar 1: Every hit lands

Combat is crisp, readable and fair; every enemy shows its tell.
*Design test:* if an attack cannot be read and avoided, it is cut or redesigned.

### Pillar 2: The dice tell the story

d20 moments create drama, never pure frustration; good play can tilt the odds.
*Design test:* every roll shows its modifiers, and no single roll ends a run.

### Pillar 3: Home between nights

The tavern is warm, alive and worth lingering in.
*Design test:* every visit has at least one new thing to see or hear.

### Pillar 4: Every night is a different tale

Tales, map routes and events make each run distinct.
*Design test:* two runs with the same Tale still differ in route and rewards.

### Anti-Pillars (What This Game Is NOT)

- **NOT a deck-builder**: inspiration from Slay the Spire is the map and the choices, not cards.
- **NOT a copy of any published tabletop game**: generic d20 ideas only; no names, monsters, settings, spells or rules text from D&D or anyone else.
- **NOT a recreation of Hades or Slay the Spire**: their structure inspires us; their names, characters, art and content do not appear.
- **NOT grindy**: meta upgrades widen options more than raise raw power.

---

## Inspiration and References

| Reference | What we take | What we do differently |
| --- | --- | --- |
| Hades | Story told through repeated deaths; a hub cast who react to your runs | Side-on platforming combat; a tavern, not an underworld; dice resolution |
| Slay the Spire | Branching floor map with visible node types; relics; meaningful choices between fights | Real-time action instead of cards |
| Tabletop role-playing (generic) | The d20, skill checks, saving throws, crits and fumbles | Our own world, names and rules |
| Dead Cells | Side-on roguelite combat feel | Story-led hub, d20 layer |

---

## Target Player Profile

| Attribute | Detail |
| --- | --- |
| **Age range** | 16 and up |
| **Gaming experience** | Mid-core to core |
| **Time availability** | 30 to 60 minute sessions |
| **Platform preference** | PC, browser, handheld |
| **Current games they play** | Action roguelites, story-rich indies |
| **What they're looking for** | A run-based game with a story worth returning for |
| **What would turn them away** | Unfair randomness; repetition without story progress |

---

## Technical Considerations

| Consideration | Assessment |
| --- | --- |
| **Engine** | Godot 4.7.2, GDScript (decided) |
| **Key technical challenges** | Data-driven content (Tales, events, enemies, relics); dialogue with story flags; save system; browser build size and performance |
| **Art style** | High-definition pixel art (see `design/art/art-bible.md`) |
| **Art pipeline complexity** | High: characters need animation frames; decided on the art decision card |
| **Audio needs** | Moderate: hit sounds, dice, tavern ambience, music per act |
| **Networking** | None |
| **Content volume** | 5 patrons, 5 Tales, 3 acts, about 10 enemy types, 3 bosses, about 20 relics, about 15 events |
| **Procedural systems** | Floor maps, room selection from hand-made chunks, loot and Tales |

---

## Risks and Open Questions

### Design Risks

- d20 randomness could feel unfair; mitigated by visible modifiers and no single-roll deaths.
- Story volume needed to keep the tavern fresh.

### Technical Risks

- Browser build size and load time.
- Many data-driven systems interacting.

### Market Risks

- A crowded genre; the hook (dice and tavern story) must show in the first minute.

### Scope Risks

- "AAA graphics" from a small team is the biggest risk; the art bible keeps the look consistent and achievable.
- A full story with variations per run is a lot of writing.

### Open Questions

- Death rules: confirm the roguelite model (keep Embers and story progress).
- Purpose: hobby, portfolio or commercial?
- Tone: proposed warm, witty and slightly eerie.

---

## MVP Definition

**Core hypothesis**: "Players will come back for another night because both the
fights and the tavern story move forward every run."

**Required for MVP**:
1. Tavern hub with at least 3 patrons and reactive lines.
2. Act 1 with a branching map, 4 enemy types, an elite and a boss.
3. d20 crits, fumbles and event skill checks.
4. Weapons, relics and level-up perks.
5. Death returns you to the tavern with Embers.

**Explicitly NOT in MVP**:
- Final Hand ending.
- Console builds.
- Voice acting.

### Scope Tiers (if budget/time shrinks)

| Tier | Content | Features | Timeline |
| --- | --- | --- | --- |
| **MVP** | Tavern, act 1, 3 Tales | Core loop, d20, map, relics | This build |
| **Vertical Slice** | Act 1 at final art quality | All core plus polish | Next |
| **Alpha** | 3 acts, 5 Tales | All features, rough content | Later |
| **Full Vision** | 3 acts, Final Hand, all patrons' arcs | Complete | Later |

---

## Next Steps

- [x] Feel prototype (prototypes/feel-room-concept)
- [ ] Systems map (`design/gdd/systems-index.md`)
- [ ] Art bible (`design/art/art-bible.md`)
- [ ] Per-system design documents
- [ ] Architecture and decision records
- [ ] Epics, stories, implementation
