class_name LuckPool
extends RefCounted
## Luck tokens (d20-resolution.md R8). Wraps [member RunData.luck] so the
## cap and the "Luck full" rule live in one place. Numbers from
## [code]balance.luck[/code].

## Emitted after any change; [param wasted] counts tokens lost at the cap.
signal changed(tokens: int, wasted: int)

var _run: RunData
var _cfg: Dictionary


func _init(run: RunData, luck_balance: Dictionary) -> void:
	_run = run
	_cfg = luck_balance


## Tokens held now.
func tokens() -> int:
	return _run.luck


## Maximum tokens held.
func max_tokens() -> int:
	return int(_cfg.get("luck_max", 3))


## Starting tokens for a new run (R13).
func start_tokens() -> int:
	return int(_cfg.get("luck_start", 1))


## Adds [param amount] tokens; tokens past the cap are lost. Returns tokens wasted.
func gain(amount: int) -> int:
	var before: int = _run.luck
	_run.luck = mini(max_tokens(), before + maxi(0, amount))
	var wasted: int = maxi(0, amount) - (_run.luck - before)
	changed.emit(_run.luck, wasted)
	return wasted


## Spends one token for a reroll. Returns false when none are held.
func spend() -> bool:
	if _run.luck <= 0:
		return false
	_run.luck -= 1
	changed.emit(_run.luck, 0)
	return true


## R8: a Luck reroll is offered only for a failed check or panel save.
static func can_offer(result: RollResult, tokens_held: int) -> bool:
	return tokens_held > 0 and not result.success and (result.kind == &"check" or result.kind == &"save")
