class_name FortuneTable
extends RefCounted
## The Fortune Roll prize table from fortune.json (tavern-hub.md, Fortune
## Roll table) plus the band names from [code]balance.meta.fortune.tiers[/code].
##
## Each band is [code]{"min", "max", "label", "effects", "_id", "_desc"}[/code];
## the rows 1 to 20 must be covered with no gap or overlap
## ([method coverage_errors], the rules pass the fortune schema leaves to its
## owner).
##
## Usage:
## [codeblock]
## var table := FortuneTable.new(db)
## var band: Dictionary = table.band(17)       # Coin and Charm
## var tier: String = table.tier_name(17)      # "Boon"
## [/codeblock]

const ROWS: int = 20

var _db: GameDb


func _init(db: GameDb) -> void:
	_db = db


## Every band in file order.
func bands() -> Array:
	return _db.fortune().get("bands", [])


## The band holding [param row], or {}.
func band(row: int) -> Dictionary:
	for b: Variant in bands():
		if b is Dictionary and row >= int(b.get("min", 0)) and row <= int(b.get("max", 0)):
			return b
	return {}


## The stable result id of [param row] (the band's _id, else its label in snake case).
func result_id(row: int) -> String:
	var b: Dictionary = band(row)
	if b.has("_id"):
		return str(b["_id"])
	return str(b.get("label", "")).to_snake_case()


## The band for a stored result id, or {}.
func band_by_id(id: String) -> Dictionary:
	for b: Variant in bands():
		if b is Dictionary and str(b.get("_id", "")) == id:
			return b
	return {}


## "Cursed", "Minor bane", "Minor boon", "Boon" or "Major boon".
func tier_name(row: int) -> String:
	for t: Variant in _db.balance_value("meta", "fortune.tiers", []):
		if t is Dictionary and row <= int(t.get("max_row", 0)):
			return str(t.get("name", ""))
	return ""


## True for rows 1 to bad_max_row (the pity streak counts these).
func is_bad(row: int) -> bool:
	return row <= _db.balance_int("meta", "fortune.bad_max_row", 7)


## Bad results in a row before pity applies.
func pity_after() -> int:
	return int(_db.fortune().get("pity", {}).get("after_bad_rolls", 2))


## The pity bonus P.
func pity_bonus() -> int:
	return int(_db.fortune().get("pity", {}).get("bonus", 5))


## Rows 1 to 20 with no gap or overlap; one message per problem.
func coverage_errors() -> PackedStringArray:
	var out := PackedStringArray()
	var owner: Array[int] = []
	owner.resize(ROWS + 1)
	owner.fill(0)
	for b: Variant in bands():
		if not (b is Dictionary):
			continue
		var lo: int = int(b.get("min", 0))
		var hi: int = int(b.get("max", 0))
		if lo > hi:
			out.append("band \"%s\" has min %d above max %d" % [b.get("label", ""), lo, hi])
			continue
		for r: int in range(maxi(1, lo), mini(ROWS, hi) + 1):
			owner[r] += 1
	for r: int in range(1, ROWS + 1):
		if owner[r] == 0:
			out.append("row %d is not covered by any band" % r)
		elif owner[r] > 1:
			out.append("row %d is covered by %d bands" % [r, owner[r]])
	return out
