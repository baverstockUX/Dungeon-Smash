class_name RebindModel
extends RefCounted
## Rebinding rules (input-and-controls.md rule 6, save-and-settings.md
## "Rebinding rules"): two keyboard slots and one gamepad slot per gameplay
## action, swap on conflict within a shared context, the last binding of a
## device cannot be cleared (except [code]drop[/code]), Escape always pauses,
## and Reset to defaults per device. Pure data in, pure data out; the
## [RebindScreen] captures input and hands the result to
## [method InputService.apply_overrides]. Unit-tested.
##
## The overrides format is InputService's:
## [code]{"keyboard": {action: ["Space", "Z"]}, "gamepad": {action: ["south", "left_y+"]}}[/code].
## [codeblock]
## var model := RebindModel.new(defaults, Profile.data.get_setting("bindings", {}))
## var r: Dictionary = model.assign("jump", RebindModel.KEYBOARD, 0, "K")
## if r["conflict"] != "": model.assign("jump", RebindModel.KEYBOARD, 0, "K", true)
## [/codeblock]

const KEYBOARD: StringName = &"keyboard"
const GAMEPAD: StringName = &"gamepad"
## Keyboard slots per action.
const KEY_SLOTS: int = 2
## The key that always pauses and is never rebound (input rule 6).
const RESERVED_KEY: String = "Escape"
## Actions allowed to have no binding at all.
const OPTIONAL_ACTIONS: PackedStringArray = ["drop"]

## Short labels for gamepad tokens (position names, Xbox-style letters).
const PAD_LABELS: Dictionary = {
	"south": "A", "east": "B", "west": "X", "north": "Y", "back": "View", "guide": "Guide",
	"start": "Menu", "left_stick": "LS", "right_stick": "RS", "left_shoulder": "LB",
	"right_shoulder": "RB", "dpad_up": "D-pad up", "dpad_down": "D-pad down",
	"dpad_left": "D-pad left", "dpad_right": "D-pad right",
	"trigger_left+": "LT", "trigger_right+": "RT",
}

## Action ids in display order.
var actions: PackedStringArray = PackedStringArray()
var _default_keys: Dictionary = {}   # action -> Array[String]
var _default_pad: Dictionary = {}    # action -> Array[String] tokens
var _contexts: Dictionary = {}       # action -> PackedStringArray
var _keys: Dictionary = {}           # action -> Array[String] (effective)
var _pad: Dictionary = {}            # action -> Array[String] (effective)


## [param defaults] is the controls.json action list (dictionaries with "id",
## "keys", "pad_buttons", "pad_axes", "contexts"); [param overrides] the saved
## bindings setting. Debug-only actions are skipped.
func _init(defaults: Array = [], overrides: Variant = {}) -> void:
	for b: Variant in defaults:
		if not (b is Dictionary) or b.get("debug_only", false):
			continue
		var id: String = str(b.get("id", ""))
		if id.is_empty():
			continue
		actions.append(id)
		_default_keys[id] = _strings(b.get("keys", []))
		var pad: Array[String] = _strings(b.get("pad_buttons", []))
		for axis: Variant in b.get("pad_axes", []):
			if axis is Dictionary:
				pad.append("%s%s" % [axis.get("axis", ""), "-" if int(axis.get("dir", 1)) < 0 else "+"])
		_default_pad[id] = pad
		_contexts[id] = PackedStringArray(_strings(b.get("contexts", [])))
	reset(KEYBOARD)
	reset(GAMEPAD)
	var ov: Dictionary = overrides if overrides is Dictionary else {}
	for device: StringName in [KEYBOARD, GAMEPAD]:
		var table: Variant = ov.get(String(device), {})
		if not (table is Dictionary):
			continue
		for action: String in table:
			if actions.has(action) and table[action] is Array:
				_store(device)[action] = _strings(table[action])


## The keys bound to [param action] (up to [constant KEY_SLOTS]).
func keys(action: String) -> Array[String]:
	return _strings(_keys.get(action, []))


## The gamepad tokens bound to [param action] (buttons, then axes).
func pad(action: String) -> Array[String]:
	return _strings(_pad.get(action, []))


## The input in [param slot] for display ("" when empty). Gamepad has one
## slot showing the first button token (sticks stay bound alongside it).
func slot_text(action: String, device: StringName, slot: int) -> String:
	if device == KEYBOARD:
		var ks: Array[String] = keys(action)
		return ks[slot] if slot < ks.size() else ""
	var tokens: Array[String] = pad(action)
	for t: String in tokens:
		if not _is_axis(t) or t.begins_with("trigger"):
			return pad_label(t)
	return pad_label(tokens[0]) if not tokens.is_empty() else ""


## A readable label for a gamepad token: "A", "RT", "Left stick down".
static func pad_label(token: String) -> String:
	if PAD_LABELS.has(token):
		return PAD_LABELS[token]
	if token.begins_with("left_") or token.begins_with("right_"):
		var side: String = "Left stick" if token.begins_with("left_") else "Right stick"
		var dir: String = ""
		match token.right(3):
			"_x-": dir = "left"
			"_x+": dir = "right"
			"_y-": dir = "up"
			"_y+": dir = "down"
		return "%s %s" % [side, dir]
	return token.capitalize()


## The other action that already uses [param input] on [param device] and
## shares a context with [param action], or "".
func conflict(action: String, device: StringName, input: String) -> String:
	var store: Dictionary = _store(device)
	for other: String in actions:
		if other == action or not _shares_context(action, other):
			continue
		if (store.get(other, []) as Array).has(input):
			return other
	return ""


## Binds [param input] to [param slot] of [param action] on [param device].
## Returns {"ok": bool, "conflict": String, "message": String}. When the input
## belongs to another action in a shared context and [param swap] is false,
## nothing changes and "conflict" names that action, so the screen can ask
## "K is Heavy. Swap them?"; with [param swap] true the two trade inputs.
func assign(action: String, device: StringName, slot: int, input: String, swap: bool = false) -> Dictionary:
	if not actions.has(action) or input.is_empty():
		return _result(false, "", "Unknown action.")
	if device == KEYBOARD and input == RESERVED_KEY:
		return _result(false, "", "Esc always pauses and cannot be rebound.")
	var other: String = conflict(action, device, input)
	if other != "" and not swap:
		return _result(false, other, "%s is %s. Swap them?" % [display_input(device, input), action_name(other)])
	var store: Dictionary = _store(device)
	var mine: Array[String] = keys(action) if device == KEYBOARD else pad(action)
	var replaced: String = ""
	if device == KEYBOARD:
		slot = clampi(slot, 0, KEY_SLOTS - 1)
		if slot < mine.size():
			replaced = mine[slot]
			if replaced == RESERVED_KEY:
				return _result(false, "", "Esc always pauses and cannot be rebound.")
			mine[slot] = input
		else:
			mine.append(input)
		# The same key twice on one action collapses to one slot.
		var dedup: Array[String] = []
		for k: String in mine:
			if not dedup.has(k):
				dedup.append(k)
		mine = dedup
	else:
		var i: int = _pad_button_index(mine)
		if i >= 0:
			replaced = mine[i]
			mine[i] = input
		else:
			mine.push_front(input)
	if other != "":
		var theirs: Array[String] = _strings(store[other])
		var at: int = theirs.find(input)
		if replaced != "" and not theirs.has(replaced):
			theirs[at] = replaced
		else:
			theirs.remove_at(at)
		store[other] = theirs
	store[action] = mine
	if other != "":
		return _result(true, other, "Swapped with %s." % action_name(other))
	return _result(true, "", "")


## Clears [param slot] of [param action]. Refused (ok false) when it is the
## last binding of that device and the action is not optional.
func clear(action: String, device: StringName, slot: int) -> Dictionary:
	if not actions.has(action):
		return _result(false, "", "Unknown action.")
	var mine: Array[String] = keys(action) if device == KEYBOARD else pad(action)
	var index: int = slot if device == KEYBOARD else _pad_button_index(mine)
	if index < 0 or index >= mine.size():
		return _result(false, "", "")
	if device == KEYBOARD and mine[index] == RESERVED_KEY:
		return _result(false, "", "Esc always pauses and cannot be rebound.")
	var remaining: int = mine.size() - 1
	if device == GAMEPAD:
		remaining = 0
		for j: int in mine.size():
			if j != index and not _is_axis(mine[j]):
				remaining += 1
	if remaining <= 0 and not OPTIONAL_ACTIONS.has(action):
		return _result(false, "", "%s needs at least one binding." % action_name(action))
	mine.remove_at(index)
	_store(device)[action] = mine
	return _result(true, "", "")


## Reset to defaults for one device.
func reset(device: StringName) -> void:
	var src: Dictionary = _default_keys if device == KEYBOARD else _default_pad
	var store: Dictionary = _store(device)
	store.clear()
	for action: String in actions:
		store[action] = _strings(src.get(action, []))


## The bindings setting to save: only actions that differ from the defaults.
func to_overrides() -> Dictionary:
	var out: Dictionary = {}
	for device: StringName in [KEYBOARD, GAMEPAD]:
		var src: Dictionary = _default_keys if device == KEYBOARD else _default_pad
		var table: Dictionary = {}
		for action: String in actions:
			var now: Array = _store(device).get(action, [])
			if now != (src.get(action, []) as Array):
				table[action] = now.duplicate()
		if not table.is_empty():
			out[String(device)] = table
	return out


## "Jump", "Use item".
static func action_name(action: String) -> String:
	var words: String = action.replace("_", " ")
	return words.left(1).to_upper() + words.substr(1)


## A keyboard key name or a gamepad label for messages.
static func display_input(device: StringName, input: String) -> String:
	return input if device == KEYBOARD else pad_label(input)


func _store(device: StringName) -> Dictionary:
	return _keys if device == KEYBOARD else _pad


func _shares_context(a: String, b: String) -> bool:
	var ca: PackedStringArray = _contexts.get(a, PackedStringArray())
	var cb: PackedStringArray = _contexts.get(b, PackedStringArray())
	if ca.is_empty() or cb.is_empty():
		return true
	for c: String in ca:
		if cb.has(c):
			return true
	return false


static func _is_axis(token: String) -> bool:
	return token.ends_with("+") or token.ends_with("-")


static func _pad_button_index(tokens: Array[String]) -> int:
	for i: int in tokens.size():
		if not _is_axis(tokens[i]) or tokens[i].begins_with("trigger"):
			return i
	return -1


static func _strings(a: Variant) -> Array[String]:
	var out: Array[String] = []
	if a is Array:
		for v: Variant in a:
			out.append(str(v))
	return out


static func _result(ok: bool, other: String, message: String) -> Dictionary:
	return {"ok": ok, "conflict": other, "message": message}
