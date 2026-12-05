class_name AudioCues
extends RefCounted
## Maps cue ids to audio streams from data/audio.json (architecture section 4
## row 20). Streams load lazily and are cached. A missing cue, or a cue whose
## stream file is missing, resolves to null so callers play nothing.
##
## Usage:
## [codeblock]
## var cues := AudioCues.new(GameData.db)
## var stream: AudioStream = cues.stream(&"dice_roll")  # may be null
## [/codeblock]

var _db: GameDb
var _cache: Dictionary = {}
var _warned: Dictionary = {}


func _init(db: GameDb) -> void:
	_db = db


## True when audio.json has an entry for [param cue].
func has(cue: StringName) -> bool:
	return _db != null and _db.has_entry(&"audio", String(cue))


## The cue's data entry ({id, stream, bus, volume_db, loop}), or empty.
func entry(cue: StringName) -> Dictionary:
	return _db.audio_cue(String(cue)) if _db != null else {}


## The loaded stream for [param cue], or null (logged once in debug builds).
func stream(cue: StringName) -> AudioStream:
	if _cache.has(cue):
		return _cache[cue]
	var e: Dictionary = entry(cue)
	var s: AudioStream = null
	if not e.is_empty() and ResourceLoader.exists(str(e.get("stream", ""))):
		s = load(str(e["stream"])) as AudioStream
	if s == null and OS.is_debug_build() and not _warned.has(cue):
		_warned[cue] = true
		print("AudioCues: cue '%s' has no playable stream; playing nothing" % cue)
	_cache[cue] = s
	return s


## Forgets cached streams (after a data reload).
func clear_cache() -> void:
	_cache.clear()
