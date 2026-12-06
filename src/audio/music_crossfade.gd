class_name MusicCrossfade
extends RefCounted
## The two-deck music crossfade rules (pure state, no nodes), driven by
## [code]AudioDirector[/code]. Each deck holds one track key (its stream path)
## and a fade [i]level[/i] from 0 to 1 that moves linearly towards a target;
## the audible amplitude is the equal-power curve [code]sin(level * PI / 2)[/code],
## so two uncorrelated tracks crossing keep a steady loudness.
##
## Rules:
## [br]- Requesting the track that is already playing (or fading in) keeps it:
##   no restart, so map and rooms share one continuous track.
## [br]- Requesting the track that is fading out fades it back in from where it
##   is (no second copy starts, so a track never plays twice at once).
## [br]- Requesting a new track starts it on the free deck at level 0 and fades
##   every other deck out. When both decks are busy, the quieter one is cut
##   (it is the nearest to silent) and reused.
## [br]- Requesting the empty key fades everything out.
##
## Usage:
## [codeblock]
## var xf := MusicCrossfade.new()
## var act: Dictionary = xf.request("res://assets/audio/music/title.ogg", 1.5, 1.5)
## if act["action"] == MusicCrossfade.START:
##     decks[act["deck"]].stream = load(act["key"]); decks[act["deck"]].play()
## for d: int in xf.step(delta):  # decks that reached silence
##     decks[d].stop()
## decks[0].volume_db = linear_to_db(xf.amplitude(0))
## [/codeblock]

## [method request] results.
const KEEP: StringName = &"keep"
const RESUME: StringName = &"resume"
const START: StringName = &"start"
const SILENCE: StringName = &"silence"
## Number of decks.
const DECKS: int = 2

var _key: Array[String] = ["", ""]
var _level: Array[float] = [0.0, 0.0]
var _target: Array[float] = [0.0, 0.0]
var _rate: Array[float] = [0.0, 0.0]


## Asks for [param key] ("" for silence). [param fade_in_s] is how long the
## incoming track takes to reach full level and [param fade_out_s] how long
## the outgoing ones take to fall silent (0 cuts). Returns
## [code]{"action": KEEP | RESUME | START | SILENCE, "deck": int, "key": String, "cut": int}[/code]:
## on START the caller loads [code]key[/code] onto [code]deck[/code] and plays
## it from the start; [code]cut[/code] is a deck to stop at once (or -1).
func request(key: String, fade_in_s: float, fade_out_s: float) -> Dictionary:
	if key.is_empty():
		for d: int in DECKS:
			_fade(d, 0.0, fade_out_s)
		return {"action": SILENCE, "deck": -1, "key": "", "cut": -1}
	for d: int in DECKS:
		if _key[d] == key and _target[d] > 0.0:
			return {"action": KEEP, "deck": d, "key": key, "cut": -1}
	for d: int in DECKS:
		if _key[d] == key:
			_fade(d, 1.0, fade_in_s)
			_fade_others(d, fade_out_s)
			return {"action": RESUME, "deck": d, "key": key, "cut": -1}
	var deck: int = _free_deck()
	var cut: int = -1
	if deck == -1:
		deck = 0 if _level[0] <= _level[1] else 1
		cut = deck
	_key[deck] = key
	_level[deck] = 0.0
	_fade(deck, 1.0, fade_in_s)
	_fade_others(deck, fade_out_s)
	return {"action": START, "deck": deck, "key": key, "cut": cut}


## Advances every fade by [param delta] seconds. Returns the decks that just
## reached silence (stop their players; their keys are cleared).
func step(delta: float) -> Array[int]:
	var silent: Array[int] = []
	for d: int in DECKS:
		if _key[d].is_empty():
			continue
		if _level[d] != _target[d]:
			_level[d] = move_toward(_level[d], _target[d], _rate[d] * delta)
		if _target[d] <= 0.0 and _level[d] <= 0.0:
			_key[d] = ""
			silent.append(d)
	return silent


## The audible amplitude (linear, 0 to 1) of deck [param d].
func amplitude(d: int) -> float:
	return sin(clampf(_level[d], 0.0, 1.0) * PI * 0.5)


## The fade level (linear progress, 0 to 1) of deck [param d].
func level(d: int) -> float:
	return _level[d]


## The track key on deck [param d] ("" when idle).
func deck_key(d: int) -> String:
	return _key[d]


## The key of the track being faded in or held ("" when heading to silence).
func current_key() -> String:
	for d: int in DECKS:
		if not _key[d].is_empty() and _target[d] > 0.0:
			return _key[d]
	return ""


## True when deck [param d] is fading out.
func is_fading_out(d: int) -> bool:
	return not _key[d].is_empty() and _target[d] <= 0.0


## Number of decks holding a track (playing or fading).
func busy_count() -> int:
	var n: int = 0
	for d: int in DECKS:
		if not _key[d].is_empty():
			n += 1
	return n


func _fade(d: int, target: float, seconds: float) -> void:
	if _key[d].is_empty():
		return
	_target[d] = target
	if seconds <= 0.0:
		_level[d] = target
		_rate[d] = 0.0
	else:
		_rate[d] = 1.0 / seconds


func _fade_others(keep: int, seconds: float) -> void:
	for d: int in DECKS:
		if d != keep:
			_fade(d, 0.0, seconds)


func _free_deck() -> int:
	for d: int in DECKS:
		if _key[d].is_empty():
			return d
	return -1
