class_name Unlocks
extends RefCounted
## Story unlocks that are never bought: backgrounds (meta-progression.md,
## Backgrounds) and Pip's nightly offer (Post-forge sinks).
##
## The background roster lives in [code]balance.meta.backgrounds[/code]
## (id, name, stat, blurb, kit, unlock conditions, effects); Pip's stock in
## [code]balance.meta.pip.stock[/code].
##
## Usage:
## [codeblock]
## var unlocks := Unlocks.new(db, flags)
## for b: Dictionary in unlocks.backgrounds():
##     print(b["name"], unlocks.is_background_unlocked(str(b["id"])))
## [/codeblock]

var _db: GameDb
var _flags: FlagStore


func _init(db: GameDb, flags: FlagStore) -> void:
	_db = db
	_flags = flags


## Every background in roster order.
func backgrounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Variant in _db.balance_value("meta", "backgrounds", []):
		if b is Dictionary:
			out.append(b)
	return out


## The background entry for [param id], or {}.
func background(id: String) -> Dictionary:
	for b: Dictionary in backgrounds():
		if str(b.get("id", "")) == id:
			return b
	return {}


## True when the background's unlock conditions hold.
func is_background_unlocked(id: String) -> bool:
	var b: Dictionary = background(id)
	return not b.is_empty() and _flags.evaluator().evaluate_all(b.get("unlock", []))


## Unlocked backgrounds in roster order.
func unlocked_backgrounds() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in backgrounds():
		if _flags.evaluator().evaluate_all(b.get("unlock", [])):
			out.append(b)
	return out


## Pip's stock rows: {"item", "name", "weight", "embers"}.
func pip_stock() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: Variant in _db.balance_value("meta", "pip.stock", []):
		if s is Dictionary:
			out.append(s)
	return out


## Draws tonight's Pip item id by weight with [param rng] (the visit stream).
func draw_pip_item(rng: RandomNumberGenerator) -> String:
	var stock: Array[Dictionary] = pip_stock()
	var total: float = 0.0
	for s: Dictionary in stock:
		total += maxf(0.0, float(s.get("weight", 0)))
	if stock.is_empty() or total <= 0.0:
		return ""
	var roll: float = rng.randf() * total
	for s: Dictionary in stock:
		roll -= maxf(0.0, float(s.get("weight", 0)))
		if roll < 0.0:
			return str(s.get("item", ""))
	return str(stock[stock.size() - 1].get("item", ""))


## Pip's stock row for [param item], or {}.
func pip_row(item: String) -> Dictionary:
	for s: Dictionary in pip_stock():
		if str(s.get("item", "")) == item:
			return s
	return {}
