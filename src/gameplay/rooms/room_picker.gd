class_name RoomPicker
extends RefCounted
## Chooses the room for a map node (rooms-and-floors.md "Room Selection",
## F5). Called at map generation so a reload never rerolls a room; every draw
## comes from the run's [code]rooms[/code] stream (d20-resolution.md R12).
##
## [codeblock]
## var picker := RoomPicker.new(db, streams)
## var room_id: String = picker.pick(1, "fight", 3, used_ids, run.tale_id)
## used_ids.append(room_id)
## [/codeblock]

const STREAM: StringName = &"rooms"

var _db: GameDb
var _streams: RngStreams


func _init(db: GameDb, streams: RngStreams) -> void:
	_db = db
	_streams = streams


## The room id for a node in [param act] of [param kind] ("fight", "elite" or
## "boss") on map [param row]. [param used] lists the ids already assigned in
## this run, oldest first. Returns "" only when no room exists for the act and
## kind at all.
func pick(act: int, kind: String, row: int, used: Array = [], tale_id: String = "") -> String:
	var candidates: Array[Dictionary] = eligible(act, kind, tale_id)
	if candidates.is_empty():
		return ""
	var fresh: Array[Dictionary] = []
	for r: Dictionary in candidates:
		if not used.has(r["id"]):
			fresh.append(r)
	if fresh.is_empty():
		return _least_recently_used(candidates, used)
	var weights: Array = []
	for r: Dictionary in fresh:
		weights.append(weight_for(r, kind, row, tale_id))
	var i: int = _streams.pick_weighted(STREAM, weights)
	if i < 0:
		i = 0
	return str(fresh[i]["id"])


## Rooms of [param act] and [param kind] allowed under [param tale_id]: a room
## that names a [code]tale_id[/code] appears only during that Tale.
func eligible(act: int, kind: String, tale_id: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in _db.pool(&"rooms"):
		if int(r.get("act", 0)) != act or str(r.get("kind", "")) != kind:
			continue
		var only: String = str(r.get("tale_id", ""))
		if only != "" and only != tale_id:
			continue
		out.append(r)
	return out


## F5 size weight for the row, times the entry's [code]weight[/code], times the
## Tale multiplier when the room carries one of the Tale's [code]room_tags[/code].
func weight_for(room: Dictionary, kind: String, row: int, tale_id: String = "") -> float:
	var w: float = float(room.get("weight", 1.0))
	if kind != "boss":
		var widths: Dictionary = _tuning("size_widths", {})
		var grid: Array = room.get("grid", [])
		var width: int = str(grid[0]).length() if not grid.is_empty() else 0
		var size: String = RoomValidator.size_class(kind, width, widths)
		w *= size_weight(size, row)
	if tale_id != "":
		var tags: Array = _db.tale(tale_id).get("room_tags", [])
		for t: Variant in room.get("tags", []):
			if tags.has(t):
				w *= float(_tuning("tale_room_tag_mult", 1.0))
				break
	return w


## F5: the weight of size class [param size] on map [param row].
func size_weight(size: String, row: int) -> float:
	var bands: Variant = _tuning("size_weights_by_row", [])
	if bands is Array:
		for band: Variant in bands:
			if band is Dictionary and row <= int(band.get("max_row", 0)):
				return float(band.get(size, 1.0))
	return 1.0


# A rooms balance value, or [param fallback] when the db carries no rooms
# section (fixture dbs in other modules' tests): plain entry weights then apply.
func _tuning(path: String, fallback: Variant) -> Variant:
	if not _db.balance_sections().has("rooms"):
		return fallback
	return _db.balance_value("rooms", path, fallback)


static func _least_recently_used(candidates: Array[Dictionary], used: Array) -> String:
	var best: String = str(candidates[0]["id"])
	var best_index: int = used.size()
	for r: Dictionary in candidates:
		var idx: int = used.rfind(r["id"])
		if idx < best_index:
			best_index = idx
			best = str(r["id"])
	return best
