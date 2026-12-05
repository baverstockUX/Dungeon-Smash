class_name RunData
extends RefCounted
## The run in progress (architecture section 3, save-and-settings.md run
## snapshot, ADR-0005 run.json). Pure model: no autoloads, no files.
##
## Only RunFlow changes [member phase]. 64-bit values ([member run_seed],
## [member map_seed], RNG state) are written as decimal strings.
## [member last_result] is memory only: it survives the deletion of run.json
## so the results screen can read it.
##
## Usage:
## [codeblock]
## var run := RunData.new()
## run.run_id = 12
## run.run_seed = 4815162342
## run.rng = Rng.streams.get_state()
## var copy := RunData.new()
## copy.from_dict(run.to_dict())
## [/codeblock]

## The two saved phases (save-and-settings.md).
const PHASE_ON_MAP: StringName = &"on_map"
const PHASE_NODE_ENTERED: StringName = &"node_entered"
## Run status (ADR-0005 idempotent run end).
const STATUS_NONE: StringName = &"none"
const STATUS_ACTIVE: StringName = &"active"
const STATUS_ENDED: StringName = &"ended"

## flags.runs_started at run start. 0 means no run.
var run_id: int = 0
## 64-bit run seed.
var run_seed: int = 0
## &"none", &"active" or &"ended".
var status: StringName = STATUS_NONE
## &"on_map" or &"node_entered".
var phase: StringName = PHASE_ON_MAP
## Saved RngStreams state ([method RngStreams.get_state] shape).
var rng: Dictionary = {}

## Act number, 1 to 3.
var act: int = 1
## Map row within the act.
var row: int = 0
## Current map node id ("" before the first choice).
var node_id: String = ""
## Seed the map layout is regenerated from.
var map_seed: int = 0
## Visited map node ids.
var visited: Array[String] = []

## Tale drawn for this run ("" for none).
var tale_id: String = ""
## Fortune Roll natural (0 when not rolled).
var fortune_value: int = 0
## Fortune band or result id.
var fortune_result_id: String = ""
## Chosen background id.
var background_id: String = ""

## Player level.
var level: int = 1
## Player xp towards the next level.
var xp: int = 0
## Current hit points.
var hp: int = 0
## Maximum hit points.
var max_hp: int = 0
## Current mana.
var mana: int = 0
## Luck points.
var luck: int = 0
## Stat modifiers: stat name (might, finesse, wits, ...) to int.
var stat_mods: Dictionary = {}
## Perk ids taken, in order (repeats mean stacks).
var perk_ids: Array[String] = []

## Gold carried.
var gold: int = 0
## Equipped weapon id.
var weapon_id: String = ""
## Equipped weapon tier.
var weapon_tier: int = 0
## Equipped spell id ("" for none).
var spell_id: String = ""
## Owned relics: [code]{"id": String, "state": Dictionary}[/code] in pickup order.
var relics: Array[Dictionary] = []
## Belt slots: consumable id or null, fixed length.
var consumables: Array = []
## Pity inputs (rare weight bonus, last attack fumbled, Fortune pity, ...).
var pity: Dictionary = {}
## Generated contents of the current node (room id and kind, stock, pre-rolled dice, ...).
var node_state: Dictionary = {}
## Embers earned this run, banked at run end.
var embers_pending: int = 0
## Run counters (fights, elites, bosses cleared, ...).
var run_stats: Dictionary = {}
## Run-scope flags.
var run_flags: Dictionary = {}
## Tale progress counters owned by tales.md.
var tale_progress: Dictionary = {}
## GameDb fingerprint at run start (resume warns when it differs).
var data_fingerprint: String = ""

## Memory only: the outcome of the run that just ended, for the results screen.
var last_result: Dictionary = {}


## True while a run is in progress.
func is_active() -> bool:
	return run_id > 0 and status == STATUS_ACTIVE


## Clears every saved field (keeps [member last_result]).
func reset() -> void:
	var keep: Dictionary = last_result
	from_dict({})
	last_result = keep


## Snapshot for run.json (SaveStore adds schema_version).
func to_dict() -> Dictionary:
	return {
		"run_id": run_id,
		"seed": str(run_seed),
		"status": String(status),
		"phase": String(phase),
		"rng": rng.duplicate(true),
		"act": act,
		"row": row,
		"node_id": node_id,
		"map": {"seed": str(map_seed), "visited": visited.duplicate()},
		"tale_id": tale_id,
		"fortune": {"value": fortune_value, "result_id": fortune_result_id},
		"background_id": background_id,
		"player": {
			"level": level, "xp": xp, "hp": hp, "max_hp": max_hp, "mana": mana,
			"luck": luck, "stat_mods": stat_mods.duplicate(true), "perk_ids": perk_ids.duplicate(),
		},
		"gold": gold,
		"weapon": {"id": weapon_id, "tier": weapon_tier},
		"spell_id": spell_id,
		"relics": relics.duplicate(true),
		"consumables": consumables.duplicate(),
		"pity": pity.duplicate(true),
		"node_state": node_state.duplicate(true),
		"embers_pending": embers_pending,
		"run_stats": run_stats.duplicate(true),
		"run_flags": run_flags.duplicate(true),
		"tale_progress": tale_progress.duplicate(true),
		"data_fingerprint": data_fingerprint,
	}


## Restores from [method to_dict] output. Missing or mistyped values take
## fresh defaults; an empty Dictionary gives a fresh, inactive run.
func from_dict(d: Dictionary) -> void:
	run_id = _int(d.get("run_id"))
	run_seed = _int(d.get("seed"))
	status = StringName(_str(d.get("status"), String(STATUS_NONE)))
	phase = StringName(_str(d.get("phase"), String(PHASE_ON_MAP)))
	rng = _dict(d.get("rng"))
	act = maxi(_int(d.get("act"), 1), 1)
	row = _int(d.get("row"))
	node_id = _str(d.get("node_id"))
	var map: Dictionary = _dict(d.get("map"))
	map_seed = _int(map.get("seed"))
	visited.assign(_str_array(map.get("visited")))
	tale_id = _str(d.get("tale_id"))
	var fortune: Dictionary = _dict(d.get("fortune"))
	fortune_value = _int(fortune.get("value"))
	fortune_result_id = _str(fortune.get("result_id"))
	background_id = _str(d.get("background_id"))
	var player: Dictionary = _dict(d.get("player"))
	level = maxi(_int(player.get("level"), 1), 1)
	xp = _int(player.get("xp"))
	hp = _int(player.get("hp"))
	max_hp = _int(player.get("max_hp"))
	mana = _int(player.get("mana"))
	luck = _int(player.get("luck"))
	stat_mods = _dict(player.get("stat_mods"))
	perk_ids.assign(_str_array(player.get("perk_ids")))
	gold = _int(d.get("gold"))
	var weapon: Dictionary = _dict(d.get("weapon"))
	weapon_id = _str(weapon.get("id"))
	weapon_tier = _int(weapon.get("tier"))
	spell_id = _str(d.get("spell_id"))
	relics.clear()
	if d.get("relics") is Array:
		for r: Variant in d["relics"]:
			if r is Dictionary and r.get("id") is String:
				relics.append({"id": r["id"], "state": _dict(r.get("state"))})
	consumables = []
	if d.get("consumables") is Array:
		for c: Variant in d["consumables"]:
			consumables.append(c if c is String else null)
	pity = _dict(d.get("pity"))
	node_state = _dict(d.get("node_state"))
	embers_pending = maxi(_int(d.get("embers_pending")), 0)
	run_stats = _dict(d.get("run_stats"))
	run_flags = _dict(d.get("run_flags"))
	tale_progress = _dict(d.get("tale_progress"))
	data_fingerprint = _str(d.get("data_fingerprint"))


static func _int(v: Variant, fallback: int = 0) -> int:
	if v is int:
		return v
	if v is float:
		return int(v)
	if v is String and (v as String).is_valid_int():
		return (v as String).to_int()
	return fallback


static func _str(v: Variant, fallback: String = "") -> String:
	return v if v is String else fallback


static func _dict(v: Variant) -> Dictionary:
	return (v as Dictionary).duplicate(true) if v is Dictionary else {}


static func _str_array(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for item: Variant in v:
			if item is String:
				out.append(item)
	return out
