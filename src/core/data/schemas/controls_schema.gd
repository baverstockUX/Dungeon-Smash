extends RefCounted
## Schema for data/controls.json, a document file (owner: input-and-controls.md, ADR-0006).
## Key names are Godot key names (OS.find_keycode_from_string), bound as physical keys.
## Pad buttons are position names: south, east, west, north, back, start,
## left_shoulder, right_shoulder, left_stick, right_stick, dpad_up, dpad_down,
## dpad_left, dpad_right. Axes: left_x, left_y, right_x, right_y,
## trigger_left, trigger_right with dir -1 or 1.


## The field schema. See [SchemaTable] and [DataValidator] for the format.
static func schema() -> Dictionary:
	var binding: Dictionary = {"type": "dict", "fields": {
		"id": {"type": "string"},
		"keys": {"type": "array", "of": {"type": "string"}, "optional": true},
		"mouse": {"type": "array", "of": {"type": "int", "min": 1, "max": 5}, "optional": true},
		"pad_buttons": {"type": "array", "of": {"type": "string"}, "optional": true},
		"pad_axes": {"type": "array", "optional": true, "of": {"type": "dict", "fields": {
			"axis": {"type": "string"},
			"dir": {"type": "int", "min": -1, "max": 1},
		}}},
		"deadzone": {"type": "number", "min": 0, "max": 1, "optional": true},
		"contexts": {"type": "array", "of": {"type": "string"}, "optional": true},
		"rebindable": {"type": "bool", "optional": true},
		"debug_only": {"type": "bool", "optional": true},
	}}
	return {
		"type": "controls", "kind": "document", "file": "controls.json",
		"fields": {
			"actions": {"type": "array", "of": binding},
			"menu": {"type": "array", "of": binding},
			"touch": {"type": "dict", "fields": {
				"reach_px": {"type": "number", "min": 0},
				"min_target_css_px": {"type": "number", "min": 0},
				"idle_opacity": {"type": "number", "min": 0, "max": 1},
				"ring_opacity": {"type": "number", "min": 0, "max": 1},
				"pressed_colour": {"type": "array", "of": {"type": "number", "min": 0, "max": 1}, "min_len": 4, "max_len": 4},
				"slide_actions": {"type": "array", "of": {"type": "string"}},
				"buttons": {"type": "array", "of": {"type": "dict", "fields": {
					"action": {"type": "string"},
					"anchor": {"type": "enum", "values": ["bottom_left", "bottom_right", "top_left", "top_right"]},
					"offset": {"type": "array", "of": {"type": "number"}, "min_len": 2, "max_len": 2},
					"radius": {"type": "number", "min": 1},
					"label": {"type": "string"},
					"contextual": {"type": "bool", "optional": true},
				}}},
			}},
		},
	}
