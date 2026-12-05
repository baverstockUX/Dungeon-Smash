class_name EndingScript
extends RefCounted
## The ending's running order (dialogue-and-story.md, Endings): the base
## "Last Orders" beats, then one vignette per patron chosen by their flag,
## then the title card, "Full House" when every thread flag is set.
##
## Narration lives in data/dialogue/ending.json (speaker "ending"); the
## order, titles and thread flags in balance.meta.ending. For each entry of
## the order, an exact line id plays that line; a patron id plays the first
## eligible line whose id starts with that patron's id.
##
## Usage:
## [codeblock]
## var script := EndingScript.new(db, flags)
## for beat: Dictionary in script.beats(): show(beat["focus"], beat["text"])
## title.text = script.title()
## [/codeblock]

## The narration speaker id.
const SPEAKER: String = "ending"
## The breakfast line shown under the "Full House" card.
const FULL_HOUSE_LINE: String = "full_house"

var _db: GameDb
var _flags: FlagStore


func _init(db: GameDb, flags: FlagStore) -> void:
	_db = db
	_flags = flags


## The beats in order: [code][{"id", "focus", "text"}][/code].
func beats() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var lines: Array = _db.speaker(SPEAKER).get("lines", [])
	var ev: ConditionEvaluator = _flags.evaluator()
	for key: Variant in _db.balance_value("meta", "ending.order", []):
		var k: String = str(key)
		for l: Variant in lines:
			if not (l is Dictionary):
				continue
			var id: String = str(l.get("id", ""))
			var matches: bool = id == k or (id.begins_with(k + "_") and id != FULL_HOUSE_LINE)
			if matches and ev.evaluate_all(l.get("conditions", [])):
				out.append(_beat(l))
				break
	return out


## True when every thread flag in balance.meta.ending.full_house_flags is set.
func is_full_house() -> bool:
	var list: Array = _db.balance_value("meta", "ending.full_house_flags", [])
	if list.is_empty():
		return false
	for f: Variant in list:
		if not _flags.get_bool(str(f)):
			return false
	return true


## The title card text.
func title() -> String:
	var key: String = "ending.title_full" if is_full_house() else "ending.title_base"
	return _db.balance_string("meta", key, "Last Orders")


## The line under the title: the breakfast scene for a Full House, else the subtitle.
func subtitle() -> String:
	if is_full_house():
		for l: Variant in _db.speaker(SPEAKER).get("lines", []):
			if l is Dictionary and str(l.get("id", "")) == FULL_HOUSE_LINE:
				return str(l.get("text", ""))
	return _db.balance_string("meta", "ending.subtitle", "")


## Marks the save: ending_seen, and ending_full_house for a Full House.
func mark_seen() -> void:
	_flags.set_value("ending_seen", true)
	if is_full_house():
		_flags.set_value("ending_full_house", true)


static func _beat(l: Dictionary) -> Dictionary:
	return {"id": str(l.get("id", "")), "focus": str(l.get("_focus", "")), "text": str(l.get("text", ""))}
