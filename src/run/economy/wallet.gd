class_name Wallet
extends RefCounted
## The run's gold (run-economy.md): a thin rule layer over [member RunData.gold].
## Gold never goes negative (acceptance criterion 12).
##
## Usage:
## [codeblock]
## var wallet := Wallet.new(RunState.data)
## if wallet.spend(90): ...
## [/codeblock]

## Emitted after every change with the new total.
signal changed(gold: int)

var _run: RunData


func _init(run: RunData) -> void:
	_run = run


## Gold held.
func gold() -> int:
	return _run.gold


## True when [param amount] can be paid.
func can_afford(amount: int) -> bool:
	return amount <= _run.gold


## Adds [param amount] (ignored when not positive). Returns the new total.
func add(amount: int) -> int:
	if amount > 0:
		_run.gold += amount
		changed.emit(_run.gold)
	return _run.gold


## Pays [param amount] when affordable. Returns false and changes nothing otherwise.
func spend(amount: int) -> bool:
	if amount < 0 or amount > _run.gold:
		return false
	if amount > 0:
		_run.gold -= amount
		changed.emit(_run.gold)
	return true


## Takes up to [param amount], never below 0 (an event demanding more than is
## held takes everything). Returns what was actually taken.
func take_up_to(amount: int) -> int:
	var taken: int = clampi(amount, 0, _run.gold)
	if taken > 0:
		_run.gold -= taken
		changed.emit(_run.gold)
	return taken
