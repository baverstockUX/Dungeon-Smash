# Input and Controls

> **Status**: Designed
> **Author**: Christian + Claude agents
> **Last Updated**: 2026-12-05
> **Last Verified**: 2026-12-05
> **Implements Pillar**: Every hit lands (inputs are never the reason a hit fails to land)

## Summary

Every interaction in Last Orders reads named actions, never devices. This doc fixes the action list, default bindings for keyboard, gamepad and touch, menu navigation, rebinding, input buffering and how button prompts follow the last device used.

> **Quick reference**: Layer: `Foundation` · Priority: `MVP` · Key deps: `Save and Settings, Game Data`

## Overview

Players move, jump, fight and talk with whichever device is in their hands: keyboard (with mouse for menus), a gamepad, or a touchscreen in the browser. The bindings proven in the feel prototype (`prototypes/feel-room-concept/main.gd`) are kept as the defaults and extended with the actions the full game needs: cast, interact, use item, map and pause. Gamepad is the lead device (game brief: "gamepad first"), keyboard is fully supported, and touch gets an on-screen layout that resizes per screen so no button is smaller than 44 CSS px. Default bindings and the touch layout are data (`data/controls.json`); the player's changes live in settings (`user://save.json`).

## Player Fantasy

The player never thinks about the controls. A press made a few frames early still happens, a thumb that slides from left to right keeps running, and the prompt on screen always shows the button in the player's hand. Switching from keyboard to a pad mid-session just works.

## Detailed Design

### Core Rules

**1. Action list.** Gameplay code reads only these actions.

| Action | Purpose | Contexts live |
|-|-|-|
| `move_left`, `move_right` | Run (analogue on stick) | Run, Tavern |
| `move_down` | Hold with `jump` to drop through a one-way platform | Run, Tavern |
| `jump` | Jump, double jump; release early to cut height | Run, Tavern |
| `attack` | Light attack, chains a 3-hit combo (weapon defines length) | Run |
| `heavy` | Heavy attack | Run |
| `dash` | Ground roll with i-frames, or air dash (one action, as proven) | Run, Tavern |
| `cast` | Cast the equipped spell | Run |
| `use_item` | Use the carried consumable | Run |
| `interact` | Talk, open, take, enter; only fires while a prompt is shown | Run, Tavern |
| `drop` | Optional single-press drop-through (unbound by default, accessibility) | Run, Tavern |
| `map` | Open the run map (read-only) or the dialogue log in Dialogue | Run, Dialogue |
| `pause` | Open the pause menu; closes it again | All except Boot |
| `ui_up/down/left/right`, `ui_accept`, `ui_cancel`, `ui_tab_prev`, `ui_tab_next` | Menu navigation | Menu, Modal, Dialogue |
| `debug_hitboxes`, `debug_reload_data` | Debug builds only (F1, F5) | All |

**2. Keyboard defaults.** Two schemes are bound at once so either hand position works (both are in the prototype).

| Action | Scheme A (WASD + JKL) | Scheme B (arrows + ZXC) |
|-|-|-|
| move left / right / down | A / D / S | Left / Right / Down |
| jump | Space | Z |
| attack | J | X |
| heavy | K | C |
| dash | L | Left Shift |
| cast | I | V |
| use_item | Q | B |
| interact | W or E | Up |
| map | Tab | M |
| pause | Esc | P |

Bindings use physical key codes (prototype rule) so AZERTY and QWERTZ players get the same positions. Mouse: menus only by default (hover focuses, left click accepts, right click cancels, wheel scrolls). Gameplay actions may be rebound to mouse buttons 1 to 5. The cursor hides after 2.0 s without mouse motion during Run and Tavern.

**3. Gamepad defaults.** Bound by button position, so Nintendo-layout pads keep the same physical layout.

| Action | Button (position) | Xbox / PlayStation / Nintendo label |
|-|-|-|
| move | Left stick or D-pad | |
| move_down | Stick down or D-pad down | |
| jump | South | A / Cross / B |
| attack | West | X / Square / Y |
| heavy | North | Y / Triangle / X |
| dash | East, and Right Bumper | B / Circle / A; RB / R1 / R |
| cast | Right Trigger | RT / R2 / ZR |
| use_item | Left Bumper | LB / L1 / L |
| interact | D-pad up, or stick up past 0.75 | |
| map | View / Back | View / Create / minus |
| pause | Menu / Start | Menu / Options / plus |
| Left Trigger | Unbound (spare for rebinding) | |

Interact gets its own direction instead of sharing a face button, so pressing it in combat can never swing a weapon, and swinging can never open a chest.

**4. Touch defaults.** Touch controls appear on the first screen touch or on any device reporting a touchscreen (prototype rule). Each finger is tracked by its touch index, so moving and attacking together works; a thumb sliding between `move_left`, `move_right` and `move_down` switches between them, other buttons do not follow a slide. Positions are offsets from a corner of the safe area, in 640x360 viewport pixels at layout scale c = 1 (see Formulas).

| Button | Anchor | Offset (x, y) | Design radius | Label |
|-|-|-|-|-|
| move_left | bottom-left | (46, -56) | 28 | arrow |
| move_right | bottom-left | (116, -56) | 28 | arrow |
| move_down | bottom-left | (81, -114) | 22 | arrow |
| use_item | bottom-left | (150, -124) | 20 | item icon |
| jump | bottom-right | (-106, -44) | 26 | JUMP |
| attack | bottom-right | (-42, -76) | 28 | ATK |
| heavy | bottom-right | (-66, -138) | 22 | HVY |
| dash | bottom-right | (-130, -104) | 22 | DASH |
| cast | bottom-right | (-34, -196) | 20 | spell icon |
| interact (contextual) | bottom-right | (-180, -50) | 22 | verb, e.g. TALK |
| map | top-right | (-74, 22) | 20 | map icon |
| pause | top-right | (-22, 22) | 20 | pause icon |

At c = 1 on a 640x360 screen these reproduce the prototype positions (attack at 598, 284; jump at 534, 316). The prototype's restart button is removed; abandoning a run is a confirmed pause-menu option. Interact is hidden unless a prompt is live. Cast and use_item are hidden when the slot is empty. Idle opacity 16%, ring 45%, pressed tint gold at 45% (prototype values). A left-handed setting mirrors both clusters horizontally. In menus, touch taps buttons directly; there is no virtual cursor.

**5. Menu navigation.** Menu actions are fixed and cannot be rebound, so a player can never lock themselves out: arrows and WASD move focus, Enter and Space accept, Esc and Backspace cancel, Q and E change tabs; on gamepad the D-pad and left stick move focus, South accepts, East cancels, bumpers change tabs. A setting swaps accept and cancel to East and South for players used to that layout. Focus wraps within a list, holding a direction repeats after 0.4 s every 0.1 s, and every screen opens with a focused default that is never destructive.

**6. Rebinding.** Settings > Controls lists every gameplay action with two keyboard slots and one gamepad slot. Selecting a slot shows "Press a key for Jump. Esc to cancel." and times out after 5 s. If the new input already belongs to another action live in the same context, the screen asks "K is Heavy. Swap them?" (Yes swaps, No cancels). Rules: Esc always pauses and cannot be rebound; every gameplay action except `drop` must keep at least one binding on each device class, so clearing the last one is refused with a message; "Reset to defaults" exists per device. Touch rebinding is the size, opacity and mirror settings at MVP; drag-to-place is Vertical Slice. Bindings save to `settings.input` in `user://save.json` (see `save-and-settings.md`).

**7. Input buffering.** A press that cannot act yet (attack startup, hurt stun, mid-roll) is held in a per-action buffer and fires on the first frame it becomes legal, if still inside its window. Jump keeps the proven 0.12 s buffer and 0.1 s coyote time. Light-attack combo queueing keeps the prototype rule (a press any time after startup of the current swing queues the next hit); `combat.md` owns combo rules. Opening any menu or modal releases all gameplay actions and clears every buffer, so a press made in a fight never confirms a menu choice.

**8. Device switching.** The game tracks one current device class: Keyboard and Mouse, Gamepad, or Touch. A significant input from another class switches it at once: a key or button press, a stick or trigger beyond 0.5, a screen touch, or mouse motion of 4 px or more in one frame (mouse motion switches only while a menu is open). On switch, every prompt glyph in the HUD, menus and world swaps on the same frame, touch controls show (Touch) or hide (others). Glyph set comes from the pad name: Xbox, PlayStation, Nintendo or Generic, overridable in settings ("Button prompts: Auto / Xbox / PlayStation / Nintendo").

### States and Transitions

| Context | Live actions | Entered by | Left by |
|-|-|-|-|
| Boot | any input | launch | any press (detects the first device, unlocks browser audio) |
| Menu | menu actions | title, pause, settings | close or choice |
| Tavern | move, jump, dash, interact, pause | arrival in tavern | cellar door, dialogue, pause |
| Run | all gameplay actions | entering a room | modal, pause, death |
| Modal | menu actions after the input lock | level-up, event, merchant, map, Hearth | choice made or closed |
| Dialogue | ui_accept, ui_up/down, map (log), pause | interact with a patron | conversation ends |
| Rebind | raw capture of one input | selecting a slot | input, Esc or 5 s timeout |

Modal and Dialogue ignore `ui_accept` for the modal input lock (0.4 s) after opening, so a held or mashed attack button cannot pick a perk. Focus loss (window unfocused, browser tab hidden) and gamepad disconnection during Run both open the pause menu.

### Interactions with Other Systems

- `player-controller.md` reads move, jump, dash and drop actions and the buffer service; it owns movement numbers.
- `combat.md` reads attack, heavy, cast and use_item, owns combo queueing, and supplies vibration events.
- `hud-and-menus.md` draws prompts with the current glyph set and hosts the Controls settings page.
- `save-and-settings.md` stores bindings, touch layout settings and prompt style.
- `game-data.md` loads `data/controls.json` (defaults) and the `input` section of `data/balance.json`.
- `tavern-hub.md`, `run-map.md`, `events.md`, `run-economy.md`, `progression.md` and `dialogue-and-story.md` use the Modal and Dialogue contexts defined here.

## Formulas

**Buffered press.** A press of action a at time t_p fires at the first legal frame t_l if `t_l - t_p <= W_a`, otherwise it is dropped.

| Variable | Meaning | Range |
|-|-|-|
| t_p | time of press (s) | any |
| t_l | first time the action is legal (s) | t_l >= t_p |
| W_a | buffer window for action a (s) | 0 to 0.25 |

Defaults: jump 0.12, heavy 0.15, dash 0.15, cast 0.15, use_item 0.10, interact 0 (never buffered). Example: dash pressed 0.10 s before a 0.25 s hurt stun ends would wait 0.10 s, which is within 0.15, so the roll fires on the first free frame. Pressed 0.20 s early it is dropped.

**Touch layout scale.** S is CSS px per viewport px; c scales every radius and offset in a cluster from its anchor.

`S = min(W_css / 640, H_css / 360)` and `c = max(k_size, (22 / S) / r_min)`; drawn radius `r_v = r_design * c`; hit radius `r_h = r_v + 8 * c`.

| Variable | Meaning | Range |
|-|-|-|
| W_css, H_css | safe-area size in CSS px (landscape) | 568x320 to 2560x1440 |
| k_size | player button size setting | 1.0 to 1.5 |
| r_min | smallest design radius in the layout | 20 |
| 22 | half the 44 CSS px minimum target | fixed |

Example (smallest supported phone, 568x320 CSS): S = min(0.8875, 0.8889) = 0.8875; 22 / 0.8875 = 24.8; c = max(1.0, 24.8 / 20) = 1.24. Cast: r_v = 24.8, diameter 49.6 viewport px = 44.0 CSS px (pass). Attack: diameter 69.4 viewport px = 61.6 CSS px. On a 1024x576 tablet S = 1.6, so c = 1.0 and the layout is the design layout. Because the whole cluster scales uniformly, gaps between buttons scale too and never close. When hit circles overlap, a touch goes to the button with the nearest centre.

**Device switch.** Switch when `class(event) != current` and the event is significant (press; |axis| >= 0.5; mouse delta >= 4 px). Example: stick drift of 0.12 never switches away from keyboard.

## Edge Cases

- **Two devices held at once** (keyboard plus pad): both always work; prompts follow whichever sent the last significant input.
- **Gamepad disconnected in a run**: pause menu opens with "Controller disconnected. Reconnect it or press any key." Gameplay resumes only from the pause menu.
- **Phone held upright**: a full-screen card says "Turn your phone sideways to play." and the game stays paused until landscape (prototype behaviour, made blocking).
- **Interact pressed with two prompts in range** (patron and notice board): the nearest interactable to the player's centre wins; ties go to the one the player faces.
- **Rebinding to a key used only in another context** (for example `map` and `interact`): allowed without a swap prompt; conflicts are checked per context.
- **Touch and drag off a button onto empty screen**: the action releases, as in the prototype.
- **Finger resting on a button when a modal opens**: all actions release; the finger must lift and touch again before the modal accepts it.
- **Unknown gamepad**: Generic glyphs (labelled by position: "South", "East") and the default position bindings.
- **Browser blocks audio until a gesture**: the Boot press is the gesture; nothing plays before it.
- **Saved binding refers to a key the current keyboard lacks**: the other slot or the gamepad still works; the Controls page marks the slot "Unavailable".

## Dependencies

| System | Direction | Interface |
|-|-|-|
| `save-and-settings.md` | this reads and writes | `settings.input` (bindings, deadzone, vibration, touch size, opacity, mirror, prompt style, accept swap) |
| `game-data.md` | this reads | `data/controls.json`, `data/balance.json` section `input` |
| `player-controller.md` | depends on this | actions, buffer service, coyote and jump buffer values |
| `combat.md` | depends on this | attack, heavy, cast, use_item; sends vibration requests |
| `hud-and-menus.md` | depends on this | current device class, glyph set, Controls page |
| `tavern-hub.md`, `dialogue-and-story.md` | depend on this | Tavern and Dialogue contexts, interact rule |
| `run-map.md`, `events.md`, `run-economy.md`, `progression.md`, `d20-resolution.md` | depend on this | Modal context and input lock for choices and Luck rerolls |

## Tuning Knobs

| Knob | File and key | Default | Safe range | Affects |
|-|-|-|-|-|
| Stick deadzone | `balance.json` `input.stick_deadzone` (player can override) | 0.4 | 0.15 to 0.6 | Drift versus responsiveness |
| Interact stick threshold | `input.interact_stick_threshold` | 0.75 | 0.6 to 0.9 | Accidental interact while running |
| Buffer windows | `input.buffer_s.<action>` | see Formulas | 0 to 0.25 | Forgiveness versus unintended actions |
| Modal input lock | `input.modal_lock_s` | 0.4 | 0.2 to 0.8 | Mashing through choices |
| Menu repeat delay, rate | `input.menu_repeat_delay_s`, `menu_repeat_rate_s` | 0.4, 0.1 | 0.25 to 0.6, 0.05 to 0.2 | List scrolling speed |
| Device switch threshold | `input.switch_axis_threshold` | 0.5 | 0.3 to 0.8 | Prompt flicker from drift |
| Touch size | `settings.input.touch_size` | 1.0 | 1.0 to 1.5 | k_size |
| Touch opacity | `settings.input.touch_opacity` | 0.16 | 0.1 to 0.6 | Visibility versus covering the game |
| Touch reach | `controls.json` `touch.reach_px` | 8 | 4 to 12 | Thumb miss rate |
| Default layout | `controls.json` `touch.buttons[]` | table above | min radius 20 | Thumb ergonomics |
| Vibration strength | `settings.input.vibration` | 1.0 | 0 to 1 | All rumble |

## Visual/Audio Requirements

Glyph sprites for Keyboard, Xbox, PlayStation, Nintendo and Generic, 12x12 and 16x16 px, readable at 1x. Touch buttons use icons plus a short text label. A soft click plays on menu focus change and a firmer one on accept.

## Game Feel

Input latency target: an action registers on the physics frame after the press (60 Hz). Touch buttons tint on press so the thumb gets confirmation without looking.

## UI Requirements

The Controls settings page, prompt widgets and touch overlay are specified in `hud-and-menus.md`.

## Cross-References

`player-controller.md`, `combat.md`, `hud-and-menus.md`, `save-and-settings.md`, `game-data.md`, `tavern-hub.md`, `dialogue-and-story.md`, `run-map.md`, `events.md`, `design/accessibility-requirements.md` (to be written).

## Acceptance Criteria

1. Every action in the action list can be performed with keyboard only, with gamepad only, and (for Run and Tavern actions) with touch only. Pass if a tester completes the tavern walk, one Fight room and one event on each device without another device.
2. With bindings at default, pressing each key and button in the tables triggers the listed action (automated: InputMap contains each default event).
3. Jump pressed up to 0.12 s before landing triggers a jump on landing; pressed 0.15 s before, it does not (unit test with a fake clock).
4. Dash pressed 0.10 s before hurt stun ends fires on the first free frame; pressed 0.20 s before, it is dropped (unit test).
5. On a 568x320 CSS viewport every visible touch button has a drawn diameter of at least 44 CSS px (automated layout test over 568x320, 667x375, 844x390, 1024x576).
6. No two touch buttons' drawn circles overlap at any k_size from 1.0 to 1.5 (automated).
7. Moving the left stick 0.6 after keyboard use switches all visible prompts to gamepad glyphs within one frame; stick input of 0.3 does not switch them.
8. Opening a perk choice while holding attack does not select a card; a fresh accept after 0.4 s does.
9. Rebinding jump's Scheme A slot to K shows "K is Heavy. Swap them?"; accepting gives jump K and heavy Space. Both work at once and persist after a restart.
10. Attempting to clear the last keyboard binding of attack is refused with an on-screen message.
11. Disconnecting the gamepad mid-room opens the pause menu within 0.1 s.
12. In the tavern, pressing attack, heavy or cast does nothing; interact next to a patron opens dialogue.

## Open Questions

- Should the touch overlay sit in the letterbox bars on phones wider than 16:9, outside the 640x360 game area? Recommended yes (thumbs stop covering play); needs a mechanism choice from ui-programmer and technical-director.
- Drag-to-place touch layout editor: Vertical Slice or later?
