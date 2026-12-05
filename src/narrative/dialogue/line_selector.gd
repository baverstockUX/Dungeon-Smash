class_name LineSelector
extends RefCounted
## Picks which line a patron says (dialogue-and-story.md, Formulas: line
## selection; ADR-0008).
##
## For speaker p on a talk this visit:
## [codeblock]
## E = { l in pool(p) : all(cond(l)) and (not seen(l) or (not once(l) and visits_since(l) >= C)) }
## if headlines_given(p) >= H: drop every non-idle line from E
## t* = max priority over E;  S = { l in E : priority(l) == t* and n_cond(l) == max n_cond }
## pick from S with P(l) = w(l) / sum(w)
## [/codeblock]
## Priority is the tier: 4 story, 3 reaction, 2 Tale, 1 idle (lines at or
## below [code]meta.dialogue.idle_priority_max[/code] are idle). A visit is the
## time between two runs, identified by the [code]runs_started[/code] flag.
## When E is empty the idle line played longest ago plays (fallback guarantee).
## Weight is the optional [code]_weight[/code] field of a line (default 1).
## Lines marked [code]_chain[/code] are reached only through another line's
## [code]next[/code] and are never picked as an opener.
##
## History lives in [member ProfileData.dialogue_history]:
## [codeblock]
## {"played": {"mara/mara_idle_clock": 3}, "count": {"mara/mara_idle_clock": 2},
##  "headlines": {"mara": {"visit": 3, "n": 1}}}
## [/codeblock]
##
## Usage:
## [codeblock]
## var sel := LineSelector.new(db, flags, Profile.data.dialogue_history, Rng.streams.cosmetic())
## var line: Dictionary = sel.pick("mara")
## sel.mark_played("mara", line)
## [/codeblock]

var _db: GameDb
var _flags: FlagStore
var _history: Dictionary
var _rng: RandomNumberGenerator
var _ce: ConditionEvaluator


## [param history] is mutated in place (normally Profile.data.dialogue_history).
## [param rng] breaks ties between equally specific lines (cosmetic: dialogue
## never changes a game roll).
func _init(db: GameDb, flags: FlagStore, history: Dictionary, rng: RandomNumberGenerator) -> void:
	_db = db
	_flags = flags
	_history = history
	_rng = rng
	_ce = flags.evaluator()
	for key: String in ["played", "count", "headlines"]:
		if not (_history.get(key) is Dictionary):
			_history[key] = {}


## The current visit number (the runs_started flag).
func visit() -> int:
	return _flags.get_int("runs_started")


## Every line of [param speaker_id] in file order.
func pool(speaker_id: String) -> Array:
	return _db.speaker(speaker_id).get("lines", [])


## True when [param line] is an idle line.
func is_idle(line: Dictionary) -> bool:
	return int(line.get("priority", 1)) <= _cfg_int("idle_priority_max", 1)


## True once [param line] has been played at least once.
func is_seen(speaker_id: String, line_id: String) -> bool:
	return int(_history["count"].get(_key(speaker_id, line_id), 0)) > 0


## Visits since [param line] last played, or a large number when never played.
func visits_since(speaker_id: String, line_id: String) -> int:
	var k: String = _key(speaker_id, line_id)
	if not _history["played"].has(k):
		return 1 << 30
	return visit() - int(_history["played"][k])


## Non-idle lines given to [param speaker_id] this visit.
func headlines_given(speaker_id: String) -> int:
	var h: Variant = _history["headlines"].get(speaker_id)
	if h is Dictionary and int(h.get("visit", -1)) == visit():
		return int(h.get("n", 0))
	return 0


## The eligible set E for [param speaker_id], before pacing.
func eligible(speaker_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var cooldown: int = _cfg_int("repeat_cooldown_visits", 3)
	for line: Dictionary in pool(speaker_id):
		if bool(line.get("_chain", false)) or not _ce.evaluate_all(line.get("conditions", [])):
			continue
		var id: String = str(line.get("id", ""))
		if is_seen(speaker_id, id):
			if bool(line.get("once", true)):
				continue
			if visits_since(speaker_id, id) < cooldown:
				continue
		out.append(line)
	return out


## The eligible set after pacing: non-idle lines removed once the visit's
## headlines for this speaker are spent.
func candidates(speaker_id: String) -> Array[Dictionary]:
	var e: Array[Dictionary] = eligible(speaker_id)
	if headlines_given(speaker_id) < _cfg_int("max_headlines_per_visit", 1):
		return e
	var idle: Array[Dictionary] = []
	for line: Dictionary in e:
		if is_idle(line):
			idle.append(line)
	return idle


## The best set S: highest priority, then most top-level conditions.
func best(lines: Array[Dictionary]) -> Array[Dictionary]:
	var top: int = -(1 << 30)
	var most: int = -1
	for line: Dictionary in lines:
		top = maxi(top, int(line.get("priority", 1)))
	for line: Dictionary in lines:
		if int(line.get("priority", 1)) == top:
			most = maxi(most, (line.get("conditions", []) as Array).size())
	var out: Array[Dictionary] = []
	for line: Dictionary in lines:
		if int(line.get("priority", 1)) == top and (line.get("conditions", []) as Array).size() == most:
			out.append(line)
	return out


## Picks the line [param speaker_id] says now, or {} when the speaker has no
## lines at all. Does not record anything; call [method mark_played].
func pick(speaker_id: String) -> Dictionary:
	var s: Array[Dictionary] = best(candidates(speaker_id))
	if s.is_empty():
		return fallback(speaker_id)
	if s.size() == 1:
		return s[0]
	var total: float = 0.0
	for line: Dictionary in s:
		total += maxf(0.0, float(line.get("_weight", 1)))
	var roll: float = _rng.randf() * total
	for line: Dictionary in s:
		roll -= maxf(0.0, float(line.get("_weight", 1)))
		if roll < 0.0:
			return line
	return s[s.size() - 1]


## The fallback line: the condition-passing idle line with the largest
## visits_since (fewest plays breaks ties, then file order).
func fallback(speaker_id: String) -> Dictionary:
	var chosen: Dictionary = {}
	var best_since: int = -1
	var best_count: int = 1 << 30
	for line: Dictionary in pool(speaker_id):
		if not is_idle(line) or not _ce.evaluate_all(line.get("conditions", [])):
			continue
		var id: String = str(line.get("id", ""))
		var since: int = visits_since(speaker_id, id)
		var count: int = int(_history["count"].get(_key(speaker_id, id), 0))
		if since > best_since or (since == best_since and count < best_count):
			chosen = line
			best_since = since
			best_count = count
	return chosen


## True when [param speaker_id] has an eligible unseen non-idle line that the
## pacing rule still allows this visit (the candle marker).
func has_fresh_line(speaker_id: String) -> bool:
	if headlines_given(speaker_id) >= _cfg_int("max_headlines_per_visit", 1):
		return false
	for line: Dictionary in eligible(speaker_id):
		if not is_idle(line) and not is_seen(speaker_id, str(line.get("id", ""))):
			return true
	return false


## Records that [param line] played this visit. [param counts_as_headline]
## is false for chained lines, which never spend the visit's headline.
func mark_played(speaker_id: String, line: Dictionary, counts_as_headline: bool = true) -> void:
	var k: String = _key(speaker_id, str(line.get("id", "")))
	var v: int = visit()
	_history["played"][k] = v
	_history["count"][k] = int(_history["count"].get(k, 0)) + 1
	if counts_as_headline and not is_idle(line):
		var n: int = headlines_given(speaker_id)
		_history["headlines"][speaker_id] = {"visit": v, "n": n + 1}


## Finds a line of [param speaker_id] by id, or {}.
func find(speaker_id: String, line_id: String) -> Dictionary:
	for line: Dictionary in pool(speaker_id):
		if str(line.get("id", "")) == line_id:
			return line
	return {}


func _key(speaker_id: String, line_id: String) -> String:
	return speaker_id + "/" + line_id


func _cfg_int(key: String, fallback_value: int) -> int:
	return _db.balance_int("meta", "dialogue." + key, fallback_value)
