class_name SettingsModel
extends RefCounted
## The settings screen's rules (save-and-settings.md Settings,
## hud-and-menus.md rule 10): which settings exist on which tab, their
## ranges and steps, display text, and Cancel (revert the tab) versus Back
## (keep). Holds a working copy of the values; the screen writes each change
## to [ProfileData] and emits [code]Bus.settings_changed[/code]. Unit-tested.
## [codeblock]
## var model := SettingsModel.new(Profile.data.effective_settings(), ui_defaults)
## model.step(&"volume_music", 1)  # 70 -> 75
## [/codeblock]

const TABS: Array[StringName] = [&"gameplay", &"display", &"audio", &"controls"]
const TAB_NAMES: Dictionary[StringName, String] = {
	&"gameplay": "Gameplay", &"display": "Display", &"audio": "Audio", &"controls": "Controls",
}

## Kinds: slider (min, max, step, suffix), choice (options), toggle.
## "desktop_only" hides an entry on web and mobile; "touch_only" shows it
## only when touch controls are in use or forced.
const SPECS: Array[Dictionary] = [
	{"key": "show_all_rolls", "tab": &"gameplay", "kind": &"toggle", "label": "Show every attack roll"},
	{"key": "damage_numbers", "tab": &"gameplay", "kind": &"toggle", "label": "Damage numbers"},
	{"key": "roll_speed", "tab": &"gameplay", "kind": &"choice", "label": "Roll speed",
		"options": [["normal", "Normal"], ["fast", "Fast"], ["instant", "Instant"]]},
	{"key": "pause_on_focus_loss", "tab": &"gameplay", "kind": &"toggle", "label": "Pause on focus loss"},
	{"key": "display_mode", "tab": &"display", "kind": &"choice", "label": "Fullscreen", "desktop_only": true,
		"options": [["windowed", "Off"], ["fullscreen", "On"]]},
	{"key": "screen_shake_pct", "tab": &"display", "kind": &"slider", "label": "Screen shake",
		"min": 0, "max": 100, "step": 25, "suffix": "%"},
	{"key": "hit_stop", "tab": &"display", "kind": &"choice", "label": "Hit-stop",
		"options": [["full", "Full"], ["reduced", "Reduced"], ["off", "Off"]]},
	{"key": "text_scale_pct", "tab": &"display", "kind": &"choice", "label": "Text size",
		"options": [[100, "100%"], [125, "125%"], [150, "150%"]]},
	{"key": "ui_scale_pct", "tab": &"display", "kind": &"choice", "label": "HUD scale",
		"options": [[100, "100%"], [125, "125%"], [150, "150%"]]},
	{"key": "pixel_perfect", "tab": &"display", "kind": &"choice", "label": "Pixel-perfect scaling",
		"options": [["auto", "Auto"], [true, "On"], [false, "Off"]]},
	{"key": "colourblind_palette", "tab": &"display", "kind": &"toggle", "label": "Colour-blind palette"},
	{"key": "reduce_flashing", "tab": &"display", "kind": &"toggle", "label": "Reduce flashing"},
	{"key": "reduce_motion", "tab": &"display", "kind": &"toggle", "label": "Reduce motion"},
	{"key": "volume_master", "tab": &"audio", "kind": &"slider", "label": "Master",
		"min": 0, "max": 100, "step": 5, "suffix": "%"},
	{"key": "volume_music", "tab": &"audio", "kind": &"slider", "label": "Music",
		"min": 0, "max": 100, "step": 5, "suffix": "%"},
	{"key": "volume_sfx", "tab": &"audio", "kind": &"slider", "label": "Effects",
		"min": 0, "max": 100, "step": 5, "suffix": "%"},
	{"key": "volume_ambience", "tab": &"audio", "kind": &"slider", "label": "Ambience",
		"min": 0, "max": 100, "step": 5, "suffix": "%"},
	{"key": "touch_button_scale_pct", "tab": &"controls", "kind": &"slider", "label": "Touch button size",
		"min": 75, "max": 150, "step": 25, "suffix": "%", "touch_only": true},
	{"key": "touch_button_opacity_pct", "tab": &"controls", "kind": &"slider", "label": "Touch button opacity",
		"min": 30, "max": 100, "step": 10, "suffix": "%", "touch_only": true},
	{"key": "touch_mirror", "tab": &"controls", "kind": &"toggle", "label": "Left-handed touch layout", "touch_only": true},
]

## Working values: key -> value.
var values: Dictionary = {}
## Keys changed since the last [method mark_clean], with their value then.
var _snapshot: Dictionary = {}


## [param settings] is the effective profile settings; [param ui_defaults]
## (balance.ui.settings_defaults) fills UI-owned keys the profile lacks.
func _init(settings: Dictionary = {}, ui_defaults: Dictionary = {}) -> void:
	for spec: Dictionary in SPECS:
		var key: String = spec["key"]
		var v: Variant = settings.get(key, ui_defaults.get(key, _first_value(spec)))
		values[key] = normalise(key, v)
	mark_clean()


## The spec dictionary for [param key], or {}.
static func spec(key: String) -> Dictionary:
	for s: Dictionary in SPECS:
		if s["key"] == key:
			return s
	return {}


## Keys on [param tab], in display order. [param desktop] false hides
## desktop-only entries; [param touch] false hides touch-only entries.
static func keys_in_tab(tab: StringName, desktop: bool = true, touch: bool = true) -> PackedStringArray:
	var out := PackedStringArray()
	for s: Dictionary in SPECS:
		if s["tab"] != tab:
			continue
		if s.get("desktop_only", false) and not desktop:
			continue
		if s.get("touch_only", false) and not touch:
			continue
		out.append(s["key"])
	return out


## Coerces [param v] into a legal value for [param key]: sliders clamp and
## snap to their step, choices fall back to the first option, toggles to bool.
static func normalise(key: String, v: Variant) -> Variant:
	var s: Dictionary = spec(key)
	match s.get("kind", &""):
		&"slider":
			var lo: int = s["min"]
			var hi: int = s["max"]
			var st: int = s["step"]
			var n: int = int(v) if (v is int or v is float) else lo
			n = clampi(n, lo, hi)
			return clampi(lo + roundi(float(n - lo) / st) * st, lo, hi)
		&"choice":
			for opt: Array in s["options"]:
				if _same(opt[0], v):
					return opt[0]
			return s["options"][0][0]
		&"toggle":
			return bool(v) if (v is bool or v is int or v is float) else false
	return v


## Current value of [param key].
func value(key: String) -> Variant:
	return values.get(key)


## Sets [param key]. Returns true when the stored value changed.
func set_value(key: String, v: Variant) -> bool:
	if not values.has(key):
		return false
	var n: Variant = normalise(key, v)
	if _same(values[key], n):
		return false
	if not _snapshot.has(key):
		_snapshot[key] = values[key]
	values[key] = n
	return true


## Moves [param key] one step ([param dir] -1 or +1): sliders by their step
## (stopping at the ends), choices cycle, toggles flip. Returns true on change.
func step(key: String, dir: int) -> bool:
	var s: Dictionary = spec(key)
	match s.get("kind", &""):
		&"slider":
			return set_value(key, int(values[key]) + int(s["step"]) * signi(dir))
		&"choice":
			var opts: Array = s["options"]
			var i: int = 0
			for j: int in opts.size():
				if _same(opts[j][0], values[key]):
					i = j
			return set_value(key, opts[posmod(i + signi(dir), opts.size())][0])
		&"toggle":
			return set_value(key, not bool(values[key]))
	return false


## What the screen shows for [param key]'s value: "75%", "Reduced", "On".
func display(key: String) -> String:
	var s: Dictionary = spec(key)
	var v: Variant = values.get(key)
	match s.get("kind", &""):
		&"slider":
			return "%d%s" % [int(v), s.get("suffix", "")]
		&"choice":
			for opt: Array in s["options"]:
				if _same(opt[0], v):
					return opt[1]
		&"toggle":
			return "On" if v else "Off"
	return str(v)


## Keys changed since the last [method mark_clean].
func dirty_keys() -> PackedStringArray:
	return PackedStringArray(_snapshot.keys())


## Cancel: restores every changed key on [param tab] (all tabs when &"")
## and returns the keys restored.
func revert(tab: StringName = &"") -> PackedStringArray:
	var out := PackedStringArray()
	for key: String in _snapshot.keys():
		if tab != &"" and spec(key).get("tab") != tab:
			continue
		values[key] = _snapshot[key]
		_snapshot.erase(key)
		out.append(key)
	return out


## Back: keeps the changes; the next Cancel reverts only later ones.
func mark_clean() -> void:
	_snapshot.clear()


static func _first_value(s: Dictionary) -> Variant:
	match s.get("kind", &""):
		&"slider":
			return s["max"]
		&"choice":
			return s["options"][0][0]
	return false


static func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return is_equal_approx(float(a), float(b))
	if a is String or a is StringName:
		return str(a) == str(b)
	return typeof(a) == typeof(b) and a == b
