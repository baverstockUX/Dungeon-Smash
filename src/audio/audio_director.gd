extends Node
## Autoload `AudioDirector` (8 of 8): bus volumes, music and pooled SFX.
##
## Every call is safe when a cue or its file is missing (it plays nothing).
## Buses Music, SFX and Ambience are created at start when the project has no
## bus layout yet. Volumes are whole percentages 0 to 100
## (save-and-settings.md).
##
## Music runs on two decks with an equal-power crossfade ([MusicCrossfade]).
## The same track asked for again keeps playing (the map, rooms and events of
## an act share one continuous track); a track that is fading out and asked
## for again fades back in rather than restarting. Scene changes pick music
## by themselves: when [code]SceneRouter[/code] starts a transition, the
## target scene's entry in [code]balance.audio.scene_music[/code] names a cue
## ([code]{act}[/code] is replaced by the run's act), [code]""[/code] for
## silence (the scene plays its own music, like the tavern's lute) or
## [code]"keep"[/code]. Music streams are loaded per request and dropped when
## silent, so a web build holds at most two decoded tracks.
##
## Ducking: [method duck] lowers all music (and world music that reads
## [method music_duck_db]) while any reason is held, for example dialogue.
##
## Usage:
## [codeblock]
## AudioDirector.play_sfx(&"dice_roll")
## AudioDirector.play_music(&"music_act1")
## AudioDirector.duck(&"dialogue", true)
## AudioDirector.set_volume_pct(&"Music", 70)
## [/codeblock]

## Buses the game uses, besides Master.
const BUSES: Array[StringName] = [&"Music", &"SFX", &"Ambience"]
## Settings key per bus.
const VOLUME_KEYS: Dictionary = {
	&"Master": "volume_master", &"Music": "volume_music", &"SFX": "volume_sfx", &"Ambience": "volume_ambience",
}
## Size of the SFX player pool.
const SFX_POOL_SIZE: int = 8
## [code]scene_music[/code] value that leaves the current music alone.
const KEEP: String = "keep"

## Cue lookup. Boot replaces it once data is loaded.
var cues: AudioCues = AudioCues.new(null)
## Returns the run's act for [code]{act}[/code] in scene music cues. Defaults
## to [code]RunState.data.act[/code] (1 when there is no run).
var act_provider: Callable = _default_act

var _cfg: Dictionary = {}
var _xfade := MusicCrossfade.new()
var _decks: Array[AudioStreamPlayer] = []
var _deck_db: Array[float] = [0.0, 0.0]
var _music_cue: StringName = &""
var _ducks: Dictionary = {}
var _duck_db: float = 0.0
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	for i: int in MusicCrossfade.DECKS:
		var deck := AudioStreamPlayer.new()
		deck.name = "MusicDeck%d" % i
		deck.bus = &"Music"
		deck.volume_db = -80.0
		add_child(deck)
		_decks.append(deck)
	for i: int in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx.append(p)
	var router: Node = get_node_or_null(^"/root/SceneRouter")
	if router != null and router.has_signal(&"transition_started"):
		router.connect(&"transition_started", _on_transition_started)


## Points cue lookup at [param db] (boot, and after a data reload) and reads
## [code]balance.audio[/code].
func use_data(db: GameDb) -> void:
	cues = AudioCues.new(db)
	_cfg = db.balance("audio") if db != null else {}


## Plays a one-shot cue on the next pooled player. Missing cue: nothing.
func play_sfx(cue: StringName) -> void:
	var s: AudioStream = cues.stream(cue)
	if s == null:
		return
	var p: AudioStreamPlayer = _sfx[_next_sfx]
	_next_sfx = (_next_sfx + 1) % _sfx.size()
	p.stream = s
	p.bus = StringName(cues.entry(cue).get("bus", "SFX"))
	p.volume_db = float(cues.entry(cue).get("volume_db", 0.0))
	p.play()


## Crossfades music to [param cue] over [param crossfade_s] seconds (a
## negative value uses [code]balance.audio.crossfade_s[/code]). A cue whose
## stream is already playing keeps playing, even under another cue name. A
## missing cue fades the music out.
func play_music(cue: StringName, crossfade_s: float = -1.0) -> void:
	var fade_in: float = crossfade_s if crossfade_s >= 0.0 else _num("crossfade_s", 1.6)
	var fade_out: float = crossfade_s if crossfade_s >= 0.0 else _num("fade_out_s", 1.4)
	var path: String = _stream_path(cue)
	if path.is_empty():
		_music_cue = &""
		_xfade.request("", fade_in, fade_out)
		return
	_music_cue = cue
	var act: Dictionary = _xfade.request(path, fade_in, fade_out)
	if act["cut"] != -1:
		_decks[act["cut"]].stop()
	if act["action"] == MusicCrossfade.START:
		var deck: AudioStreamPlayer = _decks[act["deck"]]
		var s: AudioStream = load(path) as AudioStream
		if s == null:
			_xfade.request("", fade_in, fade_out)
			return
		_set_loop(s, bool(cues.entry(cue).get("loop", true)))
		deck.stream = s
		_deck_db[act["deck"]] = float(cues.entry(cue).get("volume_db", 0.0))
		deck.volume_db = -80.0
		deck.play()
	elif act["action"] == MusicCrossfade.RESUME:
		var deck: AudioStreamPlayer = _decks[act["deck"]]
		deck.stream_paused = false
		if not deck.playing:
			deck.play()
	_apply_levels()


## Fades the music out over [param fade_s] seconds (negative: the data's
## fade_out_s).
func stop_music(fade_s: float = -1.0) -> void:
	var f: float = fade_s if fade_s >= 0.0 else _num("fade_out_s", 1.4)
	_music_cue = &""
	_xfade.request("", f, f)


## The cue last asked for (&"" after [method stop_music]).
func music_cue() -> StringName:
	return _music_cue


## The music cue that [param scene_id] asks for ([code]"keep"[/code] leaves the
## current music, "" is silence). Unlisted scenes keep.
func music_for_scene(scene_id: StringName) -> String:
	var table: Variant = _cfg.get("scene_music", {})
	if not (table is Dictionary) or not (table as Dictionary).has(String(scene_id)):
		return KEEP
	var cue: String = str((table as Dictionary)[String(scene_id)])
	if cue.contains("{act}"):
		cue = cue.replace("{act}", str(int(act_provider.call())))
	return cue


## Holds ([param on] true) or releases a duck named [param reason]. While any
## duck is held, music is lowered by [code]balance.audio.duck.<reason>_db[/code]
## (default -5 dB) with a short attack and release.
func duck(reason: StringName, on: bool) -> void:
	if on:
		var d: Dictionary = _cfg.get("duck", {}) if _cfg.get("duck") is Dictionary else {}
		var v: Variant = d.get(String(reason) + "_db", -5.0)
		_ducks[reason] = float(v) if (v is float or v is int) else -5.0
	else:
		_ducks.erase(reason)


## The current (smoothed) music duck in dB, 0 when nothing is ducking. World
## music players add it to their own level.
func music_duck_db() -> float:
	return _duck_db


## Sets [param bus] volume from a whole percentage (0 mutes).
func set_volume_pct(bus: StringName, pct: int) -> void:
	var idx: int = AudioServer.get_bus_index(bus)
	if idx == -1:
		return
	var linear: float = clampf(float(pct) / 100.0, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, linear <= 0.0)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(linear, 0.0001)))


## Applies every volume_* key in [param settings].
func apply_settings(settings: Dictionary) -> void:
	for bus: StringName in VOLUME_KEYS:
		var key: String = VOLUME_KEYS[bus]
		if settings.has(key):
			set_volume_pct(bus, int(settings[key]))


func _exit_tree() -> void:
	# Stop before the engine shuts down so no playback outlives its stream.
	for deck: AudioStreamPlayer in _decks:
		deck.stop()
		deck.stream = null


func _process(delta: float) -> void:
	var target: float = 0.0
	for v: float in _ducks.values():
		target = minf(target, v)
	var d: Dictionary = _cfg.get("duck", {}) if _cfg.get("duck") is Dictionary else {}
	var t: float = float(d.get("attack_s", 0.25)) if target < _duck_db else float(d.get("release_s", 0.6))
	_duck_db = target if t <= 0.0 else lerpf(_duck_db, target, 1.0 - exp(-delta / t))
	for deck: int in _xfade.step(delta):
		_decks[deck].stop()
		_decks[deck].stream = null
	_apply_levels()


func _apply_levels() -> void:
	for d: int in _decks.size():
		if _xfade.deck_key(d).is_empty():
			continue
		var amp: float = _xfade.amplitude(d)
		_decks[d].volume_db = _deck_db[d] + _duck_db + linear_to_db(maxf(amp, 0.0001))


func _on_transition_started(id: StringName) -> void:
	_ducks.clear()
	var cue: String = music_for_scene(id)
	if cue == KEEP:
		return
	if cue.is_empty():
		stop_music()
	else:
		play_music(StringName(cue))


func _stream_path(cue: StringName) -> String:
	if cue == &"" or not cues.has(cue):
		return ""
	var path: String = str(cues.entry(cue).get("stream", ""))
	return path if ResourceLoader.exists(path) else ""


static func _set_loop(s: AudioStream, loop: bool) -> void:
	# Loop offsets live in each file's .import settings; only the flag is forced.
	if "loop" in s:
		s.set(&"loop", loop)


func _num(key: String, fallback: float) -> float:
	var v: Variant = _cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback


func _default_act() -> int:
	var rs: Node = get_node_or_null(^"/root/RunState")
	if rs == null:
		return 1
	var data: Variant = rs.get(&"data")
	if data is RunData:
		return maxi(1, (data as RunData).act)
	return 1
