class_name EmberTally
extends RefCounted
## Embers earned by a run (meta-progression.md "Earning Embers" and its
## formula): Fight 4, Elite 10, Boss 25 per cleared node times the act
## multiplier (1, 1.5, 2), plus Mara's tip 5 at every run end, 25 for a won
## hand, 20 for the first ever completion of the Tale, and the gold
## conversion floor(gold x 0.5 / 10); rounded down once at the end.
##
## Cleared rooms are counted in [code]run_stats.rooms[act][kind][/code].
##
## Usage:
## [codeblock]
## EmberTally.record_room(run, "elite")
## run.embers_pending = EmberTally.accrued(run, db)
## var banked: int = EmberTally.final(run, db, won, first_tale)
## [/codeblock]

## Room kinds that earn Embers.
const KINDS: PackedStringArray = ["fight", "elite", "boss"]


## Counts one cleared room of [param kind] in the run's current act.
static func record_room(run: RunData, kind: String) -> void:
	if not (run.run_stats.get("rooms") is Dictionary):
		run.run_stats["rooms"] = {}
	var rooms: Dictionary = run.run_stats["rooms"]
	var key: String = str(run.act)
	if not (rooms.get(key) is Dictionary):
		rooms[key] = {}
	rooms[key][kind] = int(rooms[key].get(kind, 0)) + 1


## Cleared rooms of [param kind] in [param act].
static func rooms_cleared(run: RunData, act: int, kind: String) -> int:
	var rooms: Variant = run.run_stats.get("rooms", {})
	if rooms is Dictionary and rooms.get(str(act)) is Dictionary:
		return int(rooms[str(act)].get(kind, 0))
	return 0


## The room part of the formula, unrounded.
static func room_part(run: RunData, db: GameDb) -> float:
	var mults: Variant = db.balance_value("progression", "embers.act_mult", [1.0])
	var total: float = 0.0
	for act: int in range(1, 4):
		var m: float = 1.0
		if mults is Array and not (mults as Array).is_empty():
			m = float(mults[clampi(act - 1, 0, (mults as Array).size() - 1)])
		var sub: float = 0.0
		for kind: String in KINDS:
			sub += db.balance_float("progression", "embers." + kind, 0.0) * rooms_cleared(run, act, kind)
		total += m * sub
	return total


## Embers accrued so far (shown on the HUD): floor of the room part.
static func accrued(run: RunData, db: GameDb) -> int:
	return floori(room_part(run, db))


## The gold conversion E_gold = floor(gold x gold_rate / gold_divisor).
static func gold_part(gold: int, db: GameDb) -> int:
	var div: float = maxf(db.balance_float("progression", "embers.gold_divisor", 10.0), 1.0)
	return floori(float(maxi(gold, 0)) * db.balance_float("progression", "embers.gold_rate", 0.0) / div)


## The Embers banked at run end.
static func final(run: RunData, db: GameDb, won: bool, first_tale_completion: bool) -> int:
	var total: float = db.balance_float("progression", "embers.tip", 0.0) + room_part(run, db) + float(gold_part(run.gold, db))
	if won:
		total += db.balance_float("progression", "embers.won", 0.0)
	if first_tale_completion:
		total += db.balance_float("progression", "embers.tale_first", 0.0)
	return floori(total)
