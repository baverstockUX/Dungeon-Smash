class_name DialogueRunner
extends RefCounted
## Runs one conversation: picks the opening line, fills text variables,
## follows [code]next[/code] chains and data choices, and marks lines seen
## (dialogue-and-story.md, States and Transitions; ADR-0008).
##
## A line is "seen" when the view reports it fully revealed or skipped
## ([method complete_current]); its effects (flag sets) apply at that moment,
## once. Chained lines play regardless of pacing and never spend the visit's
## headline.
##
## Presented lines are dictionaries:
## [codeblock]
## {"speaker": "mara", "name": "Mara Vell", "portrait": "res://...png",
##  "line_id": "mara_first_visit", "text": "Sit, you're dripping...", "priority": 4,
##  "choices": [{"text": "...", "next": "line_id"}]}
## [/codeblock]
##
## Usage:
## [codeblock]
## var runner := DialogueRunner.new(db, flags, selector, GameData.effects)
## var shown: Dictionary = runner.start("mara")
## runner.complete_current()          # typewriter finished
## shown = runner.advance()            # {} when the conversation is over
## [/codeblock]

## A line was presented (text already filled).
signal line_shown(line: Dictionary)
## The conversation ran out of lines.
signal finished

var _db: GameDb
var _flags: FlagStore
var _selector: LineSelector
var _effects: EffectRegistry
var _speaker: String = ""
var _line: Dictionary = {}
var _completed: bool = false


func _init(db: GameDb, flags: FlagStore, selector: LineSelector, effects: EffectRegistry) -> void:
	_db = db
	_flags = flags
	_selector = selector
	_effects = effects


## Starts a conversation with [param speaker_id]; returns the presented line or {}.
func start(speaker_id: String) -> Dictionary:
	_speaker = speaker_id
	var line: Dictionary = _selector.pick(speaker_id)
	if line.is_empty():
		finished.emit()
		return {}
	return _present(line, true)


## Starts with a specific line id (used by scripted beats such as the arrival tale).
func start_at(speaker_id: String, line_id: String) -> Dictionary:
	_speaker = speaker_id
	var line: Dictionary = _selector.find(speaker_id, line_id)
	if line.is_empty():
		finished.emit()
		return {}
	return _present(line, false)


## The line currently on screen, or {}.
func current() -> Dictionary:
	return _presented(_line) if not _line.is_empty() else {}


## True while a line is on screen.
func is_running() -> bool:
	return not _line.is_empty()


## Marks the current line seen and applies its effects (idempotent).
func complete_current() -> void:
	if _line.is_empty() or _completed:
		return
	_completed = true
	var effects: Array = _line.get("effects", [])
	if not effects.is_empty() and _effects != null:
		var ctx := EffectContext.new(_db)
		ctx.extra = {"flags": _flags}
		ctx.source = StringName("dialogue:%s" % _line.get("id", ""))
		_effects.apply_all(effects, ctx)


## Completes the current line and moves to its [code]next[/code] line.
## Returns the next presented line, or {} (and emits [signal finished]).
func advance() -> Dictionary:
	complete_current()
	var next: Variant = _line.get("next")
	if next is String and not (next as String).is_empty():
		var line: Dictionary = _selector.find(_speaker, next)
		if not line.is_empty():
			return _present(line, false)
	_line = {}
	finished.emit()
	return {}


## Follows data choice [param index] of the current line.
func choose(index: int) -> Dictionary:
	complete_current()
	var choices: Array = _visible_choices(_line)
	if index < 0 or index >= choices.size():
		return advance()
	var line: Dictionary = _selector.find(_speaker, str(choices[index].get("next", "")))
	if line.is_empty():
		_line = {}
		finished.emit()
		return {}
	return _present(line, false)


## Ends the conversation now (Cancel). The current line counts as seen.
func close() -> void:
	complete_current()
	_line = {}
	finished.emit()


## Fills {killer_name}, {killer_a}, {tale_name}, {weapon_name}, {act_name}, {gold_lost},
## {background_name} and {hands_won} from flags and display names.
func fill(text: String) -> String:
	return DialogueRunner.fill_text(text, _db, _flags)


## Static form of [method fill], shared with the tavern's arrival caption.
static func fill_text(text: String, db: GameDb, flags: FlagStore) -> String:
	if not text.contains("{"):
		return text
	var killer: String = flags.get_string("last_run.killer")
	var tale: String = flags.get_string("last_run.tale")
	var weapon: String = flags.get_string("last_run.weapon")
	var act: int = flags.get_int("last_run.act")
	var acts: Array = db.balance_value("meta", "act_names", [])
	var bg: String = flags.get_string("background")
	var bg_name: String = humanise(bg)
	for b: Variant in db.balance_value("meta", "backgrounds", []):
		if b is Dictionary and str(b.get("id", "")) == bg:
			bg_name = str(b.get("name", bg_name))
	var killer_name: String = _display(db.enemy(killer), killer, "something in the dark")
	var vars: Dictionary = {
		"killer_name": killer_name,
		"killer_a": with_article(killer_name),
		"tale_name": _display(db.tale(tale), tale, "a tale"),
		"weapon_name": _display(db.weapon(weapon), weapon, "a borrowed blade").to_lower(),
		"act_name": str(acts[act - 1]) if act >= 1 and act <= acts.size() else "the Undercroft",
		"gold_lost": str(flags.get_int("last_run.gold_lost")),
		"background_name": bg_name.to_lower(),
		"hands_won": str(flags.get_int("hands_won")),
	}
	return text.format(vars)


## "Cellar Grunt" -> "a Cellar Grunt"; names starting with "The" or "the" are kept.
static func with_article(name: String) -> String:
	if name.is_empty() or name.begins_with("The ") or name.begins_with("the ") or name.begins_with("something"):
		return name
	return ("an " if "AEIOUaeiou".contains(name.left(1)) else "a ") + name


## "cellar_grunt" -> "Cellar Grunt".
static func humanise(id: String) -> String:
	return id.replace("_", " ").capitalize()


static func _display(entry: Dictionary, id: String, fallback: String) -> String:
	if not entry.is_empty() and entry.has("name"):
		return str(entry["name"])
	return humanise(id) if not id.is_empty() else fallback


func _present(line: Dictionary, headline: bool) -> Dictionary:
	_line = line
	_completed = false
	_selector.mark_played(_speaker, line, headline)
	var shown: Dictionary = _presented(line)
	line_shown.emit(shown)
	return shown


func _presented(line: Dictionary) -> Dictionary:
	var sp: Dictionary = _db.speaker(_speaker)
	return {
		"speaker": _speaker,
		"name": str(sp.get("name", humanise(_speaker))),
		"portrait": str(sp.get("portrait", "")),
		"line_id": str(line.get("id", "")),
		"text": fill(str(line.get("text", ""))),
		"priority": int(line.get("priority", 1)),
		"choices": _visible_choices(line),
	}


func _visible_choices(line: Dictionary) -> Array:
	var out: Array = []
	var ce := _flags.evaluator()
	for c: Variant in line.get("choices", []):
		if c is Dictionary and ce.evaluate_all(c.get("conditions", [])):
			out.append({"text": fill(str(c.get("text", ""))), "next": str(c.get("next", ""))})
	return out
