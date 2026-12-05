class_name ProfileData
extends RefCounted
## Persistent meta state: Embers, forge levels, unlocks, stats, story flags,
## dialogue history and settings (save-and-settings.md, ADR-0005 profile.json).
##
## Pure model: no file access, no autoloads. [code]SaveService[/code] writes
## [method to_dict] to user://profile.json. Story flags are stored raw here;
## FlagStore (narrative) is the validated facade that emits Bus.flag_changed.
##
## Usage:
## [codeblock]
## var p := ProfileData.new()
## p.add_embers(25)
## p.unlock(&"tales", "missing_brewer")
## p.set_setting("volume_music", 60)
## var copy := ProfileData.new()
## copy.from_dict(p.to_dict())
## [/codeblock]

## Embers total changed.
signal embers_changed(total: int)
## A raw flag changed (FlagStore re-emits it on the Bus).
signal flag_set(flag: String, value: Variant)
## A setting changed.
signal setting_changed(key: String, value: Variant)

## Upper clamp for Embers (save-and-settings.md validation fixes). Boot sets it
## from balance.meta.ember_cap.
var ember_cap: int = 99999

## Unspent Embers.
var embers: int = 0
## Embers ever earned.
var embers_lifetime: int = 0
## Forge upgrade id to level.
var forge: Dictionary = {}
## Unlock category (&"weapons", &"backgrounds", &"tales", &"renovations", ...) to unlocked ids.
var unlocks: Dictionary = {}
## Lifetime stats: name to int (runs_won, best_act, crits_total, deaths_total, ...).
var stats: Dictionary = {}
## Tavern state owned by tavern-hub.md (pip_offer_id, pip_bought, ...).
var tavern: Dictionary = {}
## Fortune state owned by the Fortune Roll (bad_streak, ...).
var fortune: Dictionary = {}
## Story flags: dotted name to bool, int or string (dialogue-and-story.md).
var flags: Dictionary = {}
## Dialogue history owned by dialogue-and-story.md (speaker id to seen line ids, ...).
var dialogue_history: Dictionary = {}
## Settings: key to value. Missing keys fall back to [member setting_defaults].
var settings: Dictionary = {}
## Defaults for settings, set at boot from balance.settings.defaults.
var setting_defaults: Dictionary = {}
## run_id of the last run whose rewards were banked (idempotent run end).
var last_concluded_run_id: int = 0
## True when the profile was edited outside the game (informational).
var modified_outside_game: bool = false


## Back to a fresh profile (keeps [member ember_cap] and [member setting_defaults]).
func reset() -> void:
	embers = 0
	embers_lifetime = 0
	forge = {}
	unlocks = {}
	stats = {}
	tavern = {}
	fortune = {}
	flags = {}
	dialogue_history = {}
	settings = {}
	last_concluded_run_id = 0
	modified_outside_game = false


# ---------------------------------------------------------------- embers

## Adds [param amount] Embers (clamped to 0 to [member ember_cap]). Positive
## amounts also count towards [member embers_lifetime].
## [codeblock]
## profile.add_embers(run.embers_pending)
## [/codeblock]
func add_embers(amount: int) -> void:
	if amount > 0:
		embers_lifetime += amount
	embers = clampi(embers + amount, 0, ember_cap)
	embers_changed.emit(embers)


## Spends [param amount] Embers. Returns false (and changes nothing) when short.
func spend_embers(amount: int) -> bool:
	if amount < 0 or amount > embers:
		return false
	embers -= amount
	embers_changed.emit(embers)
	return true


# ---------------------------------------------------------------- unlocks and forge

## True when [param id] is unlocked in [param category].
func is_unlocked(category: StringName, id: String) -> bool:
	return (unlocks.get(String(category), []) as Array).has(id)


## Unlocks [param id] in [param category]. Returns false when already unlocked.
func unlock(category: StringName, id: String) -> bool:
	var key: String = String(category)
	if not unlocks.has(key):
		unlocks[key] = []
	var list: Array = unlocks[key]
	if list.has(id):
		return false
	list.append(id)
	return true


## Ids unlocked in [param category].
func unlocked(category: StringName) -> Array:
	return unlocks.get(String(category), [])


## Forge level of [param upgrade_id] (0 when never bought).
func forge_level(upgrade_id: String) -> int:
	return int(forge.get(upgrade_id, 0))


## Sets the forge level of [param upgrade_id].
func set_forge_level(upgrade_id: String, level: int) -> void:
	forge[upgrade_id] = level


# ---------------------------------------------------------------- stats

## A lifetime stat (0 when unset).
func stat(stat_name: String) -> int:
	return int(stats.get(stat_name, 0))


## Adds [param amount] to a lifetime stat and returns the new value.
func add_stat(stat_name: String, amount: int = 1) -> int:
	stats[stat_name] = stat(stat_name) + amount
	return stats[stat_name]


## Raises a stat to [param value] if higher (for "best_act" style records).
func max_stat(stat_name: String, value: int) -> void:
	if value > stat(stat_name):
		stats[stat_name] = value


# ---------------------------------------------------------------- flags

## Raw flag value, or [param fallback] when unset. Prefer FlagStore, which
## knows registered defaults.
func get_flag(flag: String, fallback: Variant = null) -> Variant:
	return flags.get(flag, fallback)


## Sets a raw flag and emits [signal flag_set].
func set_flag(flag: String, value: Variant) -> void:
	flags[flag] = value
	flag_set.emit(flag, value)


# ---------------------------------------------------------------- settings

## A setting, else its default from [member setting_defaults], else [param fallback].
## [codeblock]
## var shake_pct: int = int(profile.get_setting("screen_shake_pct", 100))
## [/codeblock]
func get_setting(key: String, fallback: Variant = null) -> Variant:
	if settings.has(key):
		return settings[key]
	return setting_defaults.get(key, fallback)


## Sets a setting and emits [signal setting_changed].
func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	setting_changed.emit(key, value)


## Every setting with defaults filled in.
func effective_settings() -> Dictionary:
	var out: Dictionary = setting_defaults.duplicate(true)
	out.merge(settings, true)
	return out


# ---------------------------------------------------------------- serialisation

## The profile.json document body (SaveStore adds schema_version).
func to_dict() -> Dictionary:
	return {
		"meta": {
			"embers": embers,
			"embers_lifetime": embers_lifetime,
			"forge": forge.duplicate(true),
			"unlocks": unlocks.duplicate(true),
			"stats": stats.duplicate(true),
			"tavern": tavern.duplicate(true),
			"fortune": fortune.duplicate(true),
			"modified_outside_game": modified_outside_game,
		},
		"flags": flags.duplicate(true),
		"dialogue_history": dialogue_history.duplicate(true),
		"settings": settings.duplicate(true),
		"last_concluded_run_id": last_concluded_run_id,
	}


## Restores from [method to_dict] output. Unknown keys are ignored, missing or
## mistyped values take fresh defaults, numbers are clamped.
func from_dict(d: Dictionary) -> void:
	reset()
	var meta: Dictionary = d.get("meta", {}) if d.get("meta") is Dictionary else {}
	embers = clampi(_int(meta.get("embers")), 0, ember_cap)
	embers_lifetime = maxi(_int(meta.get("embers_lifetime")), 0)
	forge = _dict(meta.get("forge"))
	unlocks = _dict(meta.get("unlocks"))
	stats = _dict(meta.get("stats"))
	tavern = _dict(meta.get("tavern"))
	fortune = _dict(meta.get("fortune"))
	modified_outside_game = meta.get("modified_outside_game", false) == true
	flags = _dict(d.get("flags"))
	dialogue_history = _dict(d.get("dialogue_history"))
	settings = _dict(d.get("settings"))
	last_concluded_run_id = _int(d.get("last_concluded_run_id"))


static func _int(v: Variant) -> int:
	if v is int:
		return v
	if v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return (v as String).to_int()
	return 0


static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}
