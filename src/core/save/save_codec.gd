class_name SaveCodec
extends RefCounted
## Canonical JSON for save files: sorted keys, no whitespace (architecture section 9).
##
## [method decode] turns whole-number floats back into [int]s, because Godot's
## JSON parser returns every number as a float and saves hold no floats
## (save-and-settings.md schema rule). 64-bit values (seeds, RNG state) are
## stored as decimal strings by their owners and are untouched here.
##
## Usage:
## [codeblock]
## var text: String = SaveCodec.encode({"b": 1, "a": 2})  # {"a":2,"b":1}
## var back: Variant = SaveCodec.decode(text)              # ints stay ints
## [/codeblock]


## Canonical text for [param data].
static func encode(data: Variant) -> String:
	return JSON.stringify(data, "", true)


## Parses [param text]. Returns null when it is not valid JSON.
static func decode(text: String) -> Variant:
	if text.is_empty():
		return null
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return normalise(json.data)


## Recursively converts whole-number floats to [int] (in new containers).
static func normalise(value: Variant) -> Variant:
	if value is float:
		var f: float = value
		if f == floorf(f) and absf(f) < 9.0e15:
			return int(f)
		return f
	if value is Array:
		var out: Array = []
		for v: Variant in value:
			out.append(normalise(v))
		return out
	if value is Dictionary:
		var d: Dictionary = {}
		for k: Variant in value:
			d[k] = normalise(value[k])
		return d
	return value
