# ADR-0006: Input Actions, Remapping and Touch Overlay

## Status
Proposed (ready for acceptance; the ADR template reserves `Accepted` for the user, or technical-director on the user's explicit confirmation)

## Date
2026-12-05

## Last Verified
2026-12-05

## Decision Makers
godot-specialist (draft, written while the owner was away); owner or technical-director to accept

## Summary
Keyboard, gamepad and touch must drive the same game and be remappable. Gameplay reads named actions only; the input map is built in code from `data/controls.json` plus profile overrides, and touch uses a multitouch button overlay, with the 4.7 `VirtualJoystick` evaluated as an option.

## Engine Compatibility
| Field | Value |
|-------|-------|
| **Engine** | Godot 4.7 |
| **Domain** | Input |
| **Layer** | Core |
| **Knowledge Risk** | HIGH (4.7 device IDs, new `VirtualJoystick`, 4.6 dual focus) |
| **References Consulted** | `modules/input.md`, `breaking-changes.md`, `current-best-practices.md`, `prototypes/feel-room-concept/touch_controls.gd` |
| **Post-Cutoff APIs Used** | `InputEvent.DEVICE_ID_MOUSE` / `DEVICE_ID_KEYBOARD` (4.7); `VirtualJoystick` (4.7, spike only) |
| **Verification Required** | Two-finger move and attack on a phone; rebinding survives reload |

## ADR Dependencies
| Field | Value |
|-------|-------|
| **Depends On** | ADR-0001, ADR-0003, ADR-0005 |
| **Enables** | Player controller, menus, settings screen |
| **Blocks** | Player movement epic |
| **Ordering Note** | Project `InputMap` holds only built-in `ui_*` actions |

## Context
The prototype's `touch_controls.gd` tracked each finger by touch index and pressed actions with `Input.action_press()`, so moving and attacking together worked and sliding between arrows switched direction. Players expect rebinding on desktop.

## Decision
- Actions: `move_left`, `move_right`, `move_up`, `move_down`, `jump`, `attack`, `heavy`, `dash`, `interact`, `spell`, `consumable`, `map`, `pause`; menus use `ui_*`.
- `controls.json` lists each action with deadzone, keyboard defaults (physical keys, so AZERTY works), gamepad buttons and axis directions, and the touch layout in 640x360 units.
- `InputSetup` (system) builds `InputMap` at boot with `add_action()` and `action_add_event()`, then applies overrides from `profile.settings.bindings`. Reset restores the defaults.
- Rebind screen captures the next key, button or axis; a clash swaps the two bindings.
- Last-used device (for prompts and glyphs) is set by event type, never by `device == 0`, because 4.7 gives mouse and keyboard their own device IDs.
- Touch: a `TouchOverlay` on a CanvasLayer draws buttons, maps touch index to action, presses and releases actions, allows sliding between buttons, adds 8 px reach, and marks handled touches. Shown when a touchscreen exists or after the first touch; hidden after keyboard or pad input until the next touch.
- `VirtualJoystick`: a spike adds it as an optional "movement stick" (Dynamic mode). Adopt it only if it coexists with our buttons under multitouch and its vector can drive `move_left`/`move_right`. Default stays buttons: a side-scroller needs left and right, and buttons were proven in the prototype.

### Implementation Guidelines
- Gameplay code must read actions only, never raw events or keycodes.
- Action names must be `StringName` literals (`&"jump"`) in hot paths.
- Menus must be tested with mouse and with pad focus separately (4.6 dual focus).

## Alternatives Considered
- **Input map in `project.godot`**: editor friendly, but remapping still needs code and defaults would live in two places. Rejected.
- **Adopt `VirtualJoystick` outright**: less code, but its API is unverified and analogue movement adds little here. Deferred to the spike.
- **Touch through `TouchScreenButton` nodes**: workable; our overlay already handles slide-between and reach. Rejected for now.

## Consequences
- Positive: one action layer for all devices; bindings saved per profile; touch proven in the prototype.
- Negative: we own rebinding UI and glyph mapping.

## Risks
- Mouse emulation from touch double-fires menu clicks. Mitigation: overlay consumes its touches; menus tested on a phone.

## GDD Requirements Addressed
Foundational. Satisfies keyboard, gamepad and touch support in `design/game-brief.md`.

## Validation Criteria
Unit test builds the map from a fixture and asserts events per action; manual phone test with screenshot evidence.

## Engine Verification Notes
- Confirmed: 4.7 device ID constants; `VirtualJoystick` exists with Fixed, Dynamic and Following modes; 4.6 dual focus; SDL3 gamepad backend from 4.5 (`modules/input.md`).
- Unverified: `VirtualJoystick` properties, signals and whether it presses actions; `InputMap` and `Input.action_press()` signatures (pre-cutoff, unchanged per the reference, which documents neither).
