extends Node
## Autoload `SaveService` (4 of 8): owns the [SaveStore] and persists
## `Profile` to user://profile.json and `RunState` to user://run.json
## (ADR-0005, architecture section 9).
##
## Callers ask with [method request_save] at the GDD trigger points; requests
## in one frame coalesce into one write. Each flush writes the profile first,
## then writes run.json while a run is active, or deletes it when not. That
## order makes run end idempotent: Embers are banked and
## [code]last_concluded_run_id[/code] set in profile.json before run.json goes,
## and on load a run whose run_id equals last_concluded_run_id is discarded.
##
## Usage:
## [codeblock]
## SaveService.request_save(&"node_entered")
## var report: Dictionary = SaveService.load_all()   # boot only
## [/codeblock]

## A flush finished. [param ok] is false when any write failed.
signal saved(ok: bool)

## Save name of the profile file.
const PROFILE: String = "profile"
## Save name of the run file.
const RUN: String = "run"

## The store. Replace it (before boot loads) to point saves elsewhere.
var store: SaveStore = SaveStore.new(FilePort.new(), "user://")
## Reasons collected since the last flush (for logs).
var pending_reasons: Array[StringName] = []
## False when the browser will not keep user:// (private mode). Informational.
var storage_persistent: bool = true

var _flush_queued: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	storage_persistent = OS.is_userfs_persistent()


## Queues a save for the end of this frame. Several calls in one frame write once.
## [param reason] is a short id such as &"run_start", &"node_entered", &"settings".
func request_save(reason: StringName) -> void:
	pending_reasons.append(reason)
	if not _flush_queued:
		_flush_queued = true
		_flush.call_deferred()


## Writes immediately (tests, quit handlers). Returns true when every write succeeded.
func save_now() -> bool:
	pending_reasons.clear()
	_flush_queued = false
	var ok: bool = true
	if not store.write(PROFILE, Profile.data.to_dict()):
		ok = false
		_report_failure()
	if RunState.has_run():
		if not store.write(RUN, RunState.data.to_dict()):
			ok = false
			_report_failure()
	elif store.exists(RUN):
		store.delete(RUN)
	saved.emit(ok)
	return ok


## Reads both files into Profile and RunState (boot). Returns a report:
## [code]{"profile": SaveStore.Status, "run": SaveStore.Status, "messages": PackedStringArray}[/code].
## Messages are player-facing notices (recovery, quarantine, newer version).
func load_all() -> Dictionary:
	var messages: PackedStringArray = PackedStringArray()
	var p: SaveStore.ReadResult = store.read(PROFILE)
	match p.status:
		SaveStore.Status.OK, SaveStore.Status.RECOVERED:
			Profile.data.from_dict(p.data)
			if p.status == SaveStore.Status.RECOVERED:
				messages.append("Your last save was damaged; an earlier copy was loaded.")
		SaveStore.Status.CORRUPT:
			Profile.data.reset()
			messages.append("Your save could not be read; a copy was kept.")
		SaveStore.Status.TOO_NEW:
			Profile.data.reset()
			messages.append("This save is from a newer version. Progress will not be saved.")
		_:
			Profile.data.reset()
	var r: SaveStore.ReadResult = store.read(RUN)
	RunState.clear()
	if r.ok():
		var run := RunData.new()
		run.from_dict(r.data)
		if run.run_id > 0 and run.run_id == Profile.data.last_concluded_run_id:
			store.delete(RUN)
		else:
			RunState.begin(run)
	if not storage_persistent:
		messages.append("Progress can't be saved in this browser mode.")
	return {"profile": p.status, "run": r.status, "messages": messages}


func _flush() -> void:
	if _flush_queued:
		save_now()


func _report_failure() -> void:
	var reason: StringName = store.last_error
	push_warning("SaveService: write failed (%s)" % reason)
	Bus.save_failed.emit(reason)
