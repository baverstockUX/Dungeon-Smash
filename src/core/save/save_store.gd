class_name SaveStore
extends RefCounted
## Atomic, versioned JSON save files with backup and recovery (ADR-0005,
## architecture section 9). All I/O goes through an injected [FilePort].
##
## Files per save name (for example "profile"): [code]<name>.json[/code],
## [code]<name>.json.tmp[/code], [code]<name>.json.bak[/code]; quarantined
## unreadable files become [code]<name>.corrupt.<unix>.json[/code], and a file
## about to be migrated is copied to [code]<name>.v<N>.bak.json[/code].
##
## Write: canonical JSON; write .tmp (fail when the write returns false); read
## it back and compare; delete the old .bak; rename current to .bak; rename
## .tmp into place. One retry of the .tmp write on failure.
## Read: try the file, then .bak, then a complete .tmp. Each must parse, carry
## an integer schema_version and pass the optional validator. A file newer
## than [constant SaveMigrations.CURRENT_VERSION] is never overwritten: the
## name becomes read-only for this session.
##
## Usage:
## [codeblock]
## var store := SaveStore.new(FilePort.new(), "user://")
## store.write("profile", profile.to_dict())
## var r: SaveStore.ReadResult = store.read("profile")
## if r.status == SaveStore.Status.OK or r.status == SaveStore.Status.RECOVERED:
##     profile.from_dict(r.data)
## [/codeblock]

## Outcome of [method read].
enum Status {
	OK,         ## Read from the main file.
	RECOVERED,  ## Main file missing or bad; read from .bak or .tmp.
	MISSING,    ## No file at all (first launch).
	CORRUPT,    ## Files exist but none is readable; the main file was quarantined.
	TOO_NEW,    ## Written by a newer build; writes to this name are now refused.
}

## Result of [method read].
class ReadResult:
	extends RefCounted
	## One of [enum SaveStore.Status].
	var status: int = Status.MISSING
	## The document without its schema_version (empty unless OK or RECOVERED).
	var data: Dictionary = {}
	## "main", "bak", "tmp" or "".
	var source: String = ""
	## schema_version found in the file (before migration), or 0.
	var file_version: int = 0

	## True when [member data] can be used.
	func ok() -> bool:
		return status == Status.OK or status == Status.RECOVERED

## Failure ids reported through [member last_error] (also used for Bus.save_failed).
const ERR_READ_ONLY: StringName = &"read_only"
const ERR_WRITE: StringName = &"write_failed"
const ERR_VERIFY: StringName = &"verify_failed"
const ERR_RENAME: StringName = &"rename_failed"
## How many times a failed .tmp write is retried (save-and-settings.md: once).
const WRITE_RETRIES: int = 1

## The I/O seam.
var port: FilePort
## Folder holding the files, for example "user://".
var dir: String
## The failure id of the last failed [method write], or &"".
var last_error: StringName = &""

var _read_only: Dictionary = {}


## [param p_port] defaults to real files; [param p_dir] defaults to user://.
func _init(p_port: FilePort = null, p_dir: String = "user://") -> void:
	port = p_port if p_port != null else FilePort.new()
	dir = p_dir


## Full path of the main file for [param save_name].
func path_for(save_name: String) -> String:
	return dir.path_join(save_name + ".json")


## True when the main file or a fallback exists for [param save_name].
func exists(save_name: String) -> bool:
	var p: String = path_for(save_name)
	return port.exists(p) or port.exists(p + ".bak") or port.exists(p + ".tmp")


## True after [method read] found a file from a newer build.
func is_read_only(save_name: String) -> bool:
	return _read_only.has(save_name)


## Atomically writes [param data] (plus schema_version) as [param save_name].
## Returns false and sets [member last_error] on failure; the previous file
## is then untouched or recoverable from .bak.
## [codeblock]
## if not store.write("run", run_data.to_dict()):
##     Bus.save_failed.emit(store.last_error)
## [/codeblock]
func write(save_name: String, data: Dictionary) -> bool:
	last_error = &""
	if _read_only.has(save_name):
		last_error = ERR_READ_ONLY
		return false
	var doc: Dictionary = data.duplicate(true)
	doc["schema_version"] = SaveMigrations.CURRENT_VERSION
	var text: String = SaveCodec.encode(doc)
	var target: String = path_for(save_name)
	var tmp: String = target + ".tmp"
	var bak: String = target + ".bak"
	var written: bool = false
	for attempt: int in WRITE_RETRIES + 1:
		if port.write_text(tmp, text) and port.read_text(tmp) == text:
			written = true
			break
	if not written:
		last_error = ERR_WRITE if not port.exists(tmp) else ERR_VERIFY
		port.remove(tmp)
		return false
	if port.exists(target):
		port.remove(bak)
		if not port.rename(target, bak):
			last_error = ERR_RENAME
			return false
	if not port.rename(tmp, target):
		last_error = ERR_RENAME
		return false
	return true


## Reads [param save_name] with fallback and migration. [param validator],
## when valid, has the signature [code]func(data: Dictionary) -> bool[/code]
## and rejects a candidate that parses but is unusable.
func read(save_name: String, validator: Callable = Callable()) -> ReadResult:
	var r := ReadResult.new()
	var target: String = path_for(save_name)
	var candidates: Array[String] = [target, target + ".bak", target + ".tmp"]
	var sources: Array[String] = ["main", "bak", "tmp"]
	var any_present: bool = false
	for i: int in candidates.size():
		var p: String = candidates[i]
		if not port.exists(p):
			continue
		any_present = true
		var doc: Variant = SaveCodec.decode(port.read_text(p))
		if not (doc is Dictionary) or not (doc.get("schema_version") is int):
			continue
		var version: int = doc["schema_version"]
		if version > SaveMigrations.CURRENT_VERSION:
			_read_only[save_name] = true
			r.status = Status.TOO_NEW
			r.source = sources[i]
			r.file_version = version
			return r
		var migrated: Dictionary = doc
		if version < SaveMigrations.CURRENT_VERSION:
			port.write_text(dir.path_join("%s.v%d.bak.json" % [save_name, version]), SaveCodec.encode(doc))
			migrated = SaveMigrations.migrate(doc, StringName(save_name))
			if migrated.is_empty():
				continue
		var data: Dictionary = migrated.duplicate(true)
		data.erase("schema_version")
		if validator.is_valid() and not validator.call(data):
			continue
		r.status = Status.OK if i == 0 else Status.RECOVERED
		r.source = sources[i]
		r.data = data
		r.file_version = version
		if i == 0 and port.exists(target + ".tmp"):
			port.remove(target + ".tmp")
		return r
	if any_present:
		r.status = Status.CORRUPT
		if port.exists(target):
			var quarantine: String = dir.path_join("%s.corrupt.%d.json" % [save_name, int(Time.get_unix_time_from_system())])
			port.remove(quarantine)
			port.rename(target, quarantine)
	else:
		r.status = Status.MISSING
	return r


## Deletes the main file and its .tmp and .bak. Returns true when all are gone.
func delete(save_name: String) -> bool:
	var target: String = path_for(save_name)
	var ok: bool = port.remove(target)
	ok = port.remove(target + ".tmp") and ok
	ok = port.remove(target + ".bak") and ok
	return ok
