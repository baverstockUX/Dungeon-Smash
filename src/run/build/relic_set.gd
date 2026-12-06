class_name RelicSet
extends RefCounted
## The relics the run owns and their state (weapons-and-relics.md: no relic
## twice in a run, single-use relics go inert and stay visible). A view over
## [member RunData.relics]; the run model stays the single source of truth.
##
## Usage:
## [codeblock]
## var relics := RelicSet.new(run, db)
## if relics.add("weighted_die"):
##     print(relics.ids())
## [/codeblock]

## A relic joined the run.
signal relic_added(relic_id: String)
## A relic's hook fired (see [RelicHooks]).
signal relic_triggered(relic_id: String)

var _run: RunData
var _db: GameDb


## [param run] is modified in place; [param db] resolves relic entries.
func _init(run: RunData, db: GameDb) -> void:
	_run = run
	_db = db


## True when the run owns [param relic_id].
func has(relic_id: String) -> bool:
	return _index(relic_id) >= 0


## Owned relic ids in pickup order.
func ids() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in _run.relics:
		out.append(str(r["id"]))
	return out


## Owned relic ids that are not inert.
func active_ids() -> Array[String]:
	var out: Array[String] = []
	for r: Dictionary in _run.relics:
		if not (r.get("state", {}) as Dictionary).get("inert", false):
			out.append(str(r["id"]))
	return out


## True when [param relic_id] exists in data and is not owned yet.
func can_add(relic_id: String) -> bool:
	return _db.has_entry(&"relics", relic_id) and not has(relic_id)


## Adds [param relic_id] with an empty state. False when unknown or owned.
## On-pickup hooks are the caller's job ([method RelicHooks.dispatch] with
## [code]&"on_pickup"[/code] and [code]{"only": "relic:<id>"}[/code]).
func add(relic_id: String) -> bool:
	if not can_add(relic_id):
		return false
	_run.relics.append({"id": relic_id, "state": {}})
	relic_added.emit(relic_id)
	return true


## The live state dictionary of an owned relic ({} when not owned).
func state(relic_id: String) -> Dictionary:
	var i: int = _index(relic_id)
	if i < 0:
		return {}
	var r: Dictionary = _run.relics[i]
	if not r.has("state") or not (r["state"] is Dictionary):
		r["state"] = {}
	return r["state"]


## True when a single-use relic has been spent.
func is_inert(relic_id: String) -> bool:
	return bool(state(relic_id).get("inert", false))


## Marks a single-use relic spent (it stays in the list, greyed out).
func set_inert(relic_id: String) -> void:
	if has(relic_id):
		state(relic_id)["inert"] = true


func _index(relic_id: String) -> int:
	for i: int in _run.relics.size():
		if str(_run.relics[i].get("id", "")) == relic_id:
			return i
	return -1
