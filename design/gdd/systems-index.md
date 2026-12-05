# Systems Index: Last Orders

> **Status**: Draft
> **Created**: 2026-12-05
> **Last Updated**: 2026-12-05
> **Source Concept**: design/gdd/game-concept.md

---

## Overview

Last Orders needs a proven real-time core (movement and combat, from the feel
prototype), a d20 resolution layer that touches combat, events and hazards, a run
structure of branching floor maps across three acts, a run build (weapons, relics,
perks), and a tavern hub with reactive story. Everything content-shaped (enemies,
relics, events, Tales, dialogue) is data, so new content needs no code.

---

## Systems Enumeration

| # | System Name | Category | Priority | Status | Design Doc | Depends On |
|---|-------------|----------|----------|--------|------------|------------|
| 1 | Input and Controls (keyboard, gamepad, touch) | Core | MVP | Designed | design/gdd/input-and-controls.md | None |
| 2 | Game Data Loader (inferred) | Core | MVP | Designed | design/gdd/game-data.md | None |
| 3 | Player Controller | Core | MVP | Designed | design/gdd/player-controller.md | Input, Game Data |
| 4 | d20 Resolution | Gameplay | MVP | Designed | design/gdd/d20-resolution.md | Game Data |
| 5 | Combat (player attacks, damage, hit feedback) | Gameplay | MVP | Designed | design/gdd/combat.md | Player Controller, d20 |
| 6 | Enemies and AI | Gameplay | MVP | Designed | design/gdd/enemies.md | Combat, Game Data |
| 7 | Rooms and Floor Generation | Gameplay | MVP | Designed | design/gdd/rooms-and-floors.md | Game Data |
| 8 | Run Map (branching nodes) | Gameplay | MVP | Designed | design/gdd/run-map.md | Rooms, d20 |
| 9 | Events and Skill Checks | Gameplay | MVP | Designed | design/gdd/events.md | d20, Run Map |
| 10 | Character Progression (XP, levels, perks) | Progression | MVP | Designed | design/gdd/progression.md | Combat |
| 11 | Weapons and Relics | Economy | MVP | Designed | design/gdd/weapons-and-relics.md | Combat, d20 |
| 12 | Run Economy (gold, merchant, hearth) | Economy | MVP | Designed | design/gdd/run-economy.md | Run Map, Relics |
| 13 | Tavern Hub | Narrative | MVP | Designed | design/gdd/tavern-hub.md | Dialogue, Meta Progression |
| 14 | Dialogue and Story Flags | Narrative | MVP | Designed | design/gdd/dialogue-and-story.md | Game Data, Save |
| 15 | Tales (run variations) | Narrative | MVP | Designed | design/gdd/tales.md | Story Flags, Run Map, Enemies |
| 16 | Meta Progression (Embers, forge, unlocks) | Progression | MVP | Designed | design/gdd/meta-progression.md | Save |
| 17 | Save and Settings | Persistence | MVP | Designed | design/gdd/save-and-settings.md | None |
| 18 | HUD and Menus | UI | MVP | Designed | design/gdd/hud-and-menus.md | most gameplay systems |
| 19 | Bosses | Gameplay | Vertical Slice | Designed | design/gdd/enemies.md (Bosses section) | Enemies |
| 20 | Audio | Audio | Vertical Slice | Not Started | None | most gameplay systems |
| 21 | Accessibility options | Meta | Alpha | Not Started | design/accessibility-requirements.md | HUD, Input |

---

## Dependency Map

### Foundation Layer (no dependencies)

1. Input and Controls: every interaction reads actions, not devices.
2. Game Data Loader: all content is JSON data validated at load.
3. Save and Settings: persistence other systems read and write.

### Core Layer (depends on foundation)

1. Player Controller: depends on Input, Game Data.
2. d20 Resolution: depends on Game Data (seeded RNG service).
3. Dialogue and Story Flags: depends on Game Data, Save.

### Feature Layer (depends on core)

1. Combat: Player Controller, d20.
2. Enemies and Bosses: Combat, Game Data.
3. Rooms and Floors, Run Map, Events: Game Data, d20.
4. Progression, Weapons and Relics, Run Economy: Combat, d20, Run Map.
5. Tales: Story Flags, Run Map, Enemies.
6. Meta Progression: Save.

### Presentation Layer (depends on features)

1. Tavern Hub: Dialogue, Meta Progression, Tales.
2. HUD and Menus.

### Polish Layer

1. Audio, Accessibility.

---

## Recommended Design Order

| Order | System | Priority | Layer | Agent(s) | Est. Effort |
|-------|--------|----------|-------|----------|-------------|
| 1 | d20 Resolution | MVP | Core | systems-designer | S |
| 2 | Player Controller, Combat | MVP | Core/Feature | game-designer | M |
| 3 | Enemies and Bosses | MVP | Feature | game-designer, ai-programmer | M |
| 4 | Run Map, Rooms, Events | MVP | Feature | level-designer, systems-designer | M |
| 5 | Progression, Weapons and Relics, Run Economy | MVP | Feature | systems-designer, economy-designer | M |
| 6 | Dialogue, Tales, Tavern Hub | MVP | Feature/Presentation | narrative-director, writer | M |
| 7 | Meta Progression, Save | MVP | Foundation/Feature | economy-designer | S |
| 8 | Input, Game Data, HUD | MVP | Foundation/Presentation | ux-designer | S |

---

## Circular Dependencies

- Tavern Hub and Meta Progression read each other's state. Resolved by both reading
  and writing through the Save service, never calling each other.

---

## High-Risk Systems

| System | Risk Type | Risk Description | Mitigation |
|--------|-----------|------------------|------------|
| d20 Resolution | Design | Randomness feels unfair | Show every modifier; cap consecutive fumbles; no single roll ends a run |
| Art pipeline | Scope | "AAA" quality from a tiny team | Art bible, critic loop at 8/10, consistent palette and scale |
| Tavern Hub | Content | Needs many lines to stay fresh | Lines keyed to flags; fallback pools; Tales add lines |
| Browser build | Technical | Size and load time | Compatibility renderer, compressed textures, budget in architecture |

---

## Progress Tracker

| Metric | Count |
|--------|-------|
| Total systems identified | 21 |
| Design docs started | 18 |
| Design docs reviewed | 0 |
| Design docs approved | 0 |
| MVP systems designed | 0 of 18 |
| Vertical Slice systems designed | 0 of 2 |
