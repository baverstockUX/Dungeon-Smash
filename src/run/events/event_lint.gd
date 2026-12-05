class_name EventLint
extends RefCounted
## Design-rule checks over events data (events.md Acceptance Criteria 1 and
## F4 R1 and R4), plus the underscore extension keys the shared schema cannot
## validate (see [EventCatalogue]). Returns observations as lines; callers
## decide what to do with them.
##
## Usage:
## [codeblock]
## var problems: PackedStringArray = EventLint.new(db).check_all()
## [/codeblock]

const SEC: String = "economy"
const ZERO_RISK_BLOCKERS: Array[String] = ["damage_pct", "lose_gold", "lose_relic", "start_fight", "max_hp"]
const KNOWN_TAGS: Array[String] = ["song_eligible", "story", "fallback"]

var _db: GameDb


func _init(db: GameDb) -> void:
	_db = db


## Every problem in every event, "<event_id>: <message>".
func check_all() -> PackedStringArray:
	var out := PackedStringArray()
	for e: Dictionary in _db.entries(&"events"):
		out.append_array(check_event(e))
	var fb: String = _db.balance_string(SEC, "events.fallback_event_id")
	if not _db.has_entry(&"events", fb):
		out.append("balance: fallback event \"%s\" not found" % fb)
	return out


## Problems in one event entry.
func check_event(e: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var id: String = str(e.get("id", "?"))
	var max_text: int = _db.balance_int(SEC, "events.max_text_chars")
	var max_label: int = _db.balance_int(SEC, "events.max_label_chars")
	var max_dmg: float = _db.balance_float(SEC, "events.max_damage_pct")
	var opts: Array = e.get("options", [])
	if str(e.get("text", "")).length() > max_text:
		out.append("%s: text is longer than %d characters" % [id, max_text])
	var per_round: Dictionary = {}
	var zero_risk: bool = false
	for o: Dictionary in opts:
		var oid: String = str(o.get("id", "?"))
		per_round[EventCatalogue.option_round(o)] = int(per_round.get(EventCatalogue.option_round(o), 0)) + 1
		if str(o.get("text", "")).length() > max_label:
			out.append("%s.%s: label is longer than %d characters" % [id, oid, max_label])
		if is_zero_risk(o):
			zero_risk = true
		for fx: Dictionary in EventCatalogue.all_effects(o):
			if str(fx.get("type", "")) == "damage_pct" and float(fx.get("pct", 0)) > max_dmg:
				out.append("%s.%s: damage_pct %s exceeds %s (R4)" % [id, oid, fx.get("pct"), max_dmg])
			if str(fx.get("type", "")) == "condition" and _db.balance_value(SEC, "events.conditions.%s" % fx.get("id", ""), null) == null:
				out.append("%s.%s: unknown condition \"%s\"" % [id, oid, fx.get("id", "")])
			if str(fx.get("type", "")) == "set_flag" and RegEx.create_from_string(DataValidator.FLAG_PATTERN).search(str(fx.get("flag", ""))) == null:
				out.append("%s.%s: bad flag name \"%s\"" % [id, oid, fx.get("flag", "")])
	for r: Variant in per_round:
		var n: int = int(per_round[r])
		if int(r) == 0 and (n < 2 or n > 4):
			out.append("%s: has %d options (2 to 4 allowed)" % [id, n])
	if not zero_risk:
		out.append("%s: no zero-risk choice (R1)" % id)
	for t: String in EventCatalogue.tags(e):
		if not KNOWN_TAGS.has(t):
			out.append("%s: unknown tag \"%s\"" % [id, t])
	var owner: String = EventCatalogue.tale_only(e)
	if not owner.is_empty() and _db.is_loaded() and not _db.ids(&"tales").is_empty() and not _db.has_entry(&"tales", owner):
		out.append("%s: _tale_only \"%s\" is not in tales.json" % [id, owner])
	return out


## R1: no check, no cost and no harmful effect.
static func is_zero_risk(o: Dictionary) -> bool:
	if o.get("check") is Dictionary or not (o.get("cost", {}) as Dictionary).is_empty():
		return false
	for fx: Dictionary in EventCatalogue.all_effects(o):
		if ZERO_RISK_BLOCKERS.has(str(fx.get("type", ""))):
			return false
	return true
