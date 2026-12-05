class_name FortunePity
extends RefCounted
## Fortune Roll pity (d20-resolution.md R11, F4). The bad streak lives in the
## profile ([member ProfileData.fortune], key [constant STREAK_KEY]) and
## survives across runs. Numbers from [code]balance.d20[/code].

const STREAK_KEY: String = "bad_streak"

var _store: Dictionary
var _cfg: Dictionary


## [param store] is written in place (pass [code]Profile.data.fortune[/code]).
func _init(store: Dictionary, d20_balance: Dictionary) -> void:
	_store = store
	_cfg = d20_balance


## Consecutive standing bad rows (1 to 7).
func streak() -> int:
	return int(_store.get(STREAK_KEY, 0))


## P in F4: the pity bonus for the next roll (0 or 5).
func bonus() -> int:
	return int(_cfg.get("fortune_pity_bonus", 5)) if streak() >= int(_cfg.get("fortune_pity_streak", 2)) else 0


## Updates the streak once from the standing [param row] (after any Luck
## reroll). [param used_bonus] is true when that roll carried the pity bonus.
func record(row: int, used_bonus: bool) -> void:
	if used_bonus or row > int(_cfg.get("fortune_bad_max_row", 7)):
		_store[STREAK_KEY] = 0
	else:
		_store[STREAK_KEY] = streak() + 1
