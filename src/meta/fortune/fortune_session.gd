class_name FortuneSession
extends RefCounted
## One pre-run Fortune Roll at Ysolde's table: pity, the Luck reroll and the
## bad streak (tavern-hub.md, Fortune Roll rules 1 to 7; d20-resolution.md
## R11 and F4). The die itself is [method D20.roll_fortune].
##
## [codeblock]
## P = pity bonus if bad_streak >= pity_after else 0
## row = 20 if natural == 20 else clamp(natural + P + F, 1, 19)
## after the result stands: bad_streak = 0 if P > 0 or row > bad_max_row, else bad_streak + 1
## [/codeblock]
## The result is stored the moment the die lands in
## [member ProfileData.fortune] (key [code]pending[/code]), so reloading never
## rerolls. The Luck reroll is offered once, while the starting token is
## held; it keeps the first roll's P and its result stands. Accepting (or the
## reroll) makes the result final and updates the streak exactly once.
##
## Profile shape:
## [codeblock]
## {"bad_streak": 1, "pending": {"natural": 11, "row": 16, "pity": 5, "fortune": 0,
##   "result_id": "scroll_under_the_table", "rerolled": false, "final": false,
##   "first_natural": 0, "first_row": 0}}
## [/codeblock]
##
## Usage:
## [codeblock]
## var s := FortuneSession.new(db, Profile.data.fortune, D20.new(streams), forge.fortune_bonus(), 1, flags)
## var r: Dictionary = s.roll()
## if s.can_reroll(): r = s.reroll()
## s.accept()
## [/codeblock]

const PENDING: String = "pending"
const STREAK: String = "bad_streak"

var _db: GameDb
var _state: Dictionary
var _d20: D20
var _fortune_bonus: int
var _luck: int
var _flags: FlagStore
var _table: FortuneTable


## [param state] is mutated in place (normally Profile.data.fortune).
## [param luck_tokens] is the run's starting Luck. [param flags] may be null
## (unit tests); when given, pity flags are written when the result stands.
func _init(db: GameDb, state: Dictionary, d20: D20, fortune_bonus: int, luck_tokens: int, flags: FlagStore = null) -> void:
	_db = db
	_state = state
	_d20 = d20
	_fortune_bonus = fortune_bonus
	_luck = luck_tokens
	_flags = flags
	_table = FortuneTable.new(db)


## Consecutive standing bad results.
func bad_streak() -> int:
	return int(_state.get(STREAK, 0))


## The pity bonus the next roll gets.
func pity_bonus() -> int:
	return _table.pity_bonus() if bad_streak() >= _table.pity_after() else 0


## The stored result, or {} before the roll.
func pending() -> Dictionary:
	var p: Variant = _state.get(PENDING)
	return p if p is Dictionary else {}


## True once the die has landed this visit.
func has_result() -> bool:
	return not pending().is_empty()


## True once the result stands (accepted or rerolled).
func is_final() -> bool:
	return bool(pending().get("final", false))


## True while the Luck reroll is still on offer.
func can_reroll() -> bool:
	var p: Dictionary = pending()
	return not p.is_empty() and not bool(p.get("final", false)) and not bool(p.get("rerolled", false)) and _luck >= 1


## Throws the die. Returns the stored result (the existing one if already rolled).
func roll() -> Dictionary:
	if has_result():
		return pending()
	var p: int = pity_bonus()
	var r: RollResult = _d20.roll_fortune(p, _fortune_bonus)
	_state[PENDING] = _make(r, p, false)
	return pending()


## Spends the starting Luck token to roll again with the same P; the new
## result stands. Returns the new result ({} when not allowed).
func reroll() -> Dictionary:
	if not can_reroll():
		return {}
	var first: Dictionary = pending()
	var p: int = int(first.get("pity", 0))
	var r: RollResult = _d20.roll_fortune(p, _fortune_bonus)
	var next: Dictionary = _make(r, p, true)
	next["first_natural"] = int(first.get("natural", 0))
	next["first_row"] = int(first.get("row", 0))
	_state[PENDING] = next
	_stand()
	return pending()


## Lets the current result stand (no reroll). Idempotent.
func accept() -> Dictionary:
	if has_result() and not is_final():
		_stand()
	return pending()


## True when the starting Luck token was spent on the reroll.
func luck_spent() -> bool:
	return bool(pending().get("rerolled", false))


## Forgets the result after the cellar door opens (the streak is kept).
func clear() -> void:
	_state.erase(PENDING)


## The plate terms in roll-panel order: [code][{"label": "d20", "value": 11}, {"label": "Pity", "value": 5}][/code].
func terms(result: Dictionary = {}) -> Array[Dictionary]:
	var p: Dictionary = result if not result.is_empty() else pending()
	var out: Array[Dictionary] = [{"label": "d20", "value": int(p.get("natural", 0))}]
	if int(p.get("pity", 0)) > 0:
		out.append({"label": "pity", "value": int(p["pity"])})
	if int(p.get("fortune", 0)) > 0:
		out.append({"label": "fortune", "value": int(p["fortune"])})
	return out


## "d20 (11) + pity 5 + fortune 1 = 17", or "NATURAL 20" for a natural 20.
func plate_text(result: Dictionary = {}) -> String:
	var p: Dictionary = result if not result.is_empty() else pending()
	if int(p.get("natural", 0)) == _db.balance_int("meta", "fortune.major_row", 20):
		return "NATURAL 20"
	var parts := PackedStringArray()
	for t: Dictionary in terms(p):
		if t["label"] == "d20":
			parts.append("d20 (%d)" % t["value"])
		else:
			parts.append("%s %d" % [t["label"], t["value"]])
	return "%s = %d" % [" + ".join(parts), int(p.get("row", 0))]


func _make(r: RollResult, p: int, rerolled: bool) -> Dictionary:
	var row: int = r.total()
	return {
		"natural": r.natural, "row": row, "pity": p, "fortune": _fortune_bonus,
		"result_id": _table.result_id(row), "rerolled": rerolled, "final": false,
		"first_natural": 0, "first_row": 0,
	}


func _stand() -> void:
	var p: Dictionary = pending()
	p["final"] = true
	var used_pity: bool = int(p.get("pity", 0)) > 0
	var row: int = int(p.get("row", 0))
	if used_pity or not _table.is_bad(row):
		_state[STREAK] = 0
	else:
		_state[STREAK] = mini(bad_streak() + 1, _table.pity_after())
	if _flags != null:
		_flags.set_value("last_run.pity_applied", used_pity)
		if used_pity:
			_flags.add("pity_triggered_total", 1)
