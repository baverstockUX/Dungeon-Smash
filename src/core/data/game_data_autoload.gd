extends Node
## Autoload `GameData` (1 of 8): owns the live [GameDb] and the [EffectRegistry].
##
## Boot calls [method load_all] once, after features registered their effect
## types into [member effects] (src/app/composition.gd). Composition roots
## pass [member db] into systems; systems never read this autoload.
##
## Debug desktop builds run from the editor poll data file times every
## balance.debug.reload_poll_s and reload on the debug_reload_data action (F5).
## A reload swaps only when the staging copy has zero errors.
##
## Usage:
## [codeblock]
## var flow := RunFlow.new(GameData.db, Rng.streams, RunState.data)
## if GameData.error_count() > 0: ...
## [/codeblock]

## Emitted after a failed debug reload with the staging errors.
signal reload_failed(errors: Array[DataError])

## The effect vocabulary. Features register into it before [method load_all].
var effects: EffectRegistry = EffectRegistry.new()
## The live content.
var db: GameDb = GameDb.new(null, effects)

var _poll_elapsed: float = 0.0
var _mtimes: Dictionary = {}
var _hot_reload: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_hot_reload = OS.is_debug_build() and OS.has_feature("editor") and not OS.has_feature("web")
	set_process(false)


## Loads and validates res://data (or [param dir]). Prints every error line.
## Returns the error count.
## [codeblock]
## var n: int = GameData.load_all()
## [/codeblock]
func load_all(dir: String = GameDb.DATA_DIR) -> int:
	db = GameDb.new(null, effects)
	var n: int = db.load_from_dir(dir)
	for line: String in db.error_lines():
		if line.begins_with("DATA ERROR"):
			printerr(line)
		else:
			print(line)
	if _hot_reload:
		_mtimes = _scan_mtimes()
		set_process(true)
	return n


## Loads [param dicts] instead of files (composition-root tests and tools).
func load_dicts(dicts: Dictionary) -> int:
	db = GameDb.new(null, effects)
	return db.load_from_dicts(dicts)


## Error count of the live data.
func error_count() -> int:
	return db.error_count()


## Shortcut for [method GameDb.balance].
func balance(section: String) -> Dictionary:
	return db.balance(section)


## Reloads now (debug). Returns true when new data was swapped in.
func reload_now(changed_file: String = "*") -> bool:
	var errs: Array[DataError] = []
	if db.reload(errs, changed_file):
		Bus.data_reloaded.emit(changed_file)
		Bus.toast_requested.emit("Data reloaded: %s" % changed_file)
		return true
	for e: DataError in errs:
		printerr(e.format())
	reload_failed.emit(errs)
	return false


func _process(delta: float) -> void:
	_poll_elapsed += delta
	if _poll_elapsed < db.balance_float("debug", "reload_poll_s", 1.0):
		return
	_poll_elapsed = 0.0
	var now: Dictionary = _scan_mtimes()
	var changed: String = ""
	for f: String in now:
		if _mtimes.get(f, -1) != now[f]:
			changed = f
	_mtimes = now
	if not changed.is_empty():
		reload_now(changed)


func _unhandled_input(event: InputEvent) -> void:
	if _hot_reload and InputMap.has_action(&"debug_reload_data") and event.is_action_pressed(&"debug_reload_data"):
		reload_now()


func _scan_mtimes() -> Dictionary:
	var out: Dictionary = {}
	var dir: String = db.source_dir()
	if dir.is_empty():
		return out
	var folders: Array[String] = [""]
	for sub: String in DirAccess.get_directories_at(dir):
		folders.append(sub + "/")
	for prefix: String in folders:
		for f: String in DirAccess.get_files_at(dir.path_join(prefix)):
			if f.ends_with(".json"):
				out[prefix + f] = FileAccess.get_modified_time(dir.path_join(prefix + f))
	return out
