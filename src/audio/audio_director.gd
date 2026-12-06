extends Node
## Autoload `AudioDirector` (8 of 8): bus volumes, music and pooled SFX.
##
## Every call is safe when a cue or its file is missing (it plays nothing).
## Buses Music, SFX and Ambience (and AmbienceRain, the rain's muffled
## sub-bus of Ambience) are created at start when the project has no bus
## layout yet. Volumes are whole percentages 0 to 100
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
## Ambience ducks too, by its own smaller amount ([method ambience_duck_db]).
##
## Ambience: the rain is one looping bed ([AmbienceBed]) that lives here, so
## it carries across scene changes. Each scene's entry in
## [code]balance.audio.ambience.rain.scenes[/code] gives its level and its
## muffle (0 open air, 1 heard through the tavern's windows: a low-pass on
## the [code]AmbienceRain[/code] sub-bus); an unlisted scene (the cellar)
## fades the rain out. The tavern eases it with its own rain
## ([method set_rain_intensity]). A missing rain file plays nothing. Fires
## are [PositionalAmbience] players in their scenes.
##
## Usage:
## [codeblock]
## AudioDirector.play_sfx(&"dice_roll")
## AudioDirector.play_music(&"music_act1")
## AudioDirector.duck(&"dialogue", true)
## AudioDirector.set_volume_pct(&"Music", 70)
## AudioDirector.set_rain_intensity(0.4)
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
## Sub-bus of Ambience that carries the rain through a low-pass filter.
const RAIN_BUS: StringName = &"AmbienceRain"
## Default ambience duck in dB for a reason with no
## [code]balance.audio.ambience.duck.<reason>_db[/code].
const AMBIENCE_DUCK_DB: float = -3.0

## Cue lookup. Boot replaces it once data is loaded.
var cues: AudioCues = AudioCues.new(null)
## Returns the run's act for [code]{act}[/code] in scene music cues. Defaults
## to [code]RunState.data.act[/code] (1 when there is no run).
var act_provider: Callable = _default_act
## Returns the current map node's kind ([code]"elite"[/code], [code]"fight"[/code]
## and so on) for [code]scene_music_by_kind[/code]. Defaults to
## [code]RunState.data.node_state.kind[/code] ("" when there is no run).
var kind_provider: Callable = _default_kind

var _cfg: Dictionary = {}
var _xfade := MusicCrossfade.new()
var _decks: Array[AudioStreamPlayer] = []
var _deck_db: Array[float] = [0.0, 0.0]
var _music_cue: StringName = &""
var _ducks: Dictionary = {}
var _duck_db: float = 0.0
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0
var _amb_cfg: Dictionary = {}
var _amb_ducks: Dictionary = {}
var _amb_duck_db: float = 0.0
var _rain := AmbienceBed.new()
var _rain_player: AudioStreamPlayer
var _rain_lowpass: AudioEffectLowPassFilter


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# The buses live in res://default_bus_layout.tres. Adding a bus at run time
	# silences every sound in the web build (Godot's sample playback mirrors
	# the bus layout into Web Audio and loses it), so this is only a fallback
	# for a missing layout and must not run in the shipped game.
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
	_build_rain_bus()
	_rain_player = AudioStreamPlayer.new()
	_rain_player.name = "Rain"
	_rain_player.bus = RAIN_BUS
	_rain_player.volume_db = AmbienceBed.SILENT_DB
	add_child(_rain_player)
	var router: Node = get_node_or_null(^"/root/SceneRouter")
	if router != null and router.has_signal(&"transition_started"):
		router.connect(&"transition_started", _on_transition_started)


## Points cue lookup at [param db] (boot, and after a data reload) and reads
## [code]balance.audio[/code].
func use_data(db: GameDb) -> void:
	cues = AudioCues.new(db)
	_cfg = db.balance("audio") if db != null else {}
	_amb_cfg = _cfg.get("ambience", {}) if _cfg.get("ambience") is Dictionary else {}
	var rain: Dictionary = _rain_cfg()
	_rain.scale_smoothing_s = maxf(0.0, _numd(rain, "intensity_smoothing_s", 1.0))
	if _rain_lowpass != null:
		_rain_lowpass.db = _slope(int(_numd(rain, "muffle_slope_db", 12.0)))
		_rain_lowpass.resonance = clampf(_numd(rain, "muffle_resonance", 0.5), 0.0, 1.0)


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
	return resolve_scene_cue(_cfg, scene_id, int(act_provider.call()), str(kind_provider.call()))


## Pure lookup behind [method music_for_scene]: [code]scene_music_by_kind[/code]
## (scene id, then node kind) wins over [code]scene_music[/code]; unlisted
## scenes keep; [code]{act}[/code] becomes [param act].
## [codeblock]
## AudioDirector.resolve_scene_cue(cfg, &"combat_room", 1, "elite") # "music_elite"
## [/codeblock]
static func resolve_scene_cue(cfg: Dictionary, scene_id: StringName, act: int, kind: String) -> String:
	var cue: String = KEEP
	var by_kind: Variant = cfg.get("scene_music_by_kind", {})
	var table: Variant = cfg.get("scene_music", {})
	if by_kind is Dictionary and (by_kind as Dictionary).get(String(scene_id)) is Dictionary \
			and ((by_kind as Dictionary)[String(scene_id)] as Dictionary).has(kind):
		cue = str(((by_kind as Dictionary)[String(scene_id)] as Dictionary)[kind])
	elif table is Dictionary and (table as Dictionary).has(String(scene_id)):
		cue = str((table as Dictionary)[String(scene_id)])
	else:
		return KEEP
	if cue.contains("{act}"):
		cue = cue.replace("{act}", str(maxi(1, act)))
	return cue


## Holds ([param on] true) or releases a duck named [param reason]. While any
## duck is held, music is lowered by [code]balance.audio.duck.<reason>_db[/code]
## (default -5 dB) and ambience by
## [code]balance.audio.ambience.duck.<reason>_db[/code] (default -3 dB),
## with a short attack and release.
func duck(reason: StringName, on: bool) -> void:
	if on:
		var d: Dictionary = _cfg.get("duck", {}) if _cfg.get("duck") is Dictionary else {}
		var v: Variant = d.get(String(reason) + "_db", -5.0)
		_ducks[reason] = float(v) if (v is float or v is int) else -5.0
		var a: Dictionary = _amb_cfg.get("duck", {}) if _amb_cfg.get("duck") is Dictionary else {}
		_amb_ducks[reason] = minf(0.0, _numd(a, String(reason) + "_db", AMBIENCE_DUCK_DB))
	else:
		_ducks.erase(reason)
		_amb_ducks.erase(reason)


## The current (smoothed) music duck in dB, 0 when nothing is ducking. World
## music players add it to their own level.
func music_duck_db() -> float:
	return _duck_db


## The current (smoothed) ambience duck in dB, 0 when nothing is ducking.
## Ambience players ([PositionalAmbience]) add it to their own level.
func ambience_duck_db() -> float:
	return _amb_duck_db


## Sets the rain ambience for scene [param scene_id] from
## [code]balance.audio.ambience.rain.scenes[/code]: its level and muffle,
## faded over [code]fade_s[/code]; an unlisted scene fades the rain out over
## [code]fade_out_s[/code]. Runs by itself when [code]SceneRouter[/code]
## starts a transition. No rain file: nothing plays.
func set_scene_ambience(scene_id: StringName) -> void:
	var rain: Dictionary = _rain_cfg()
	var scenes: Dictionary = rain.get("scenes", {}) if rain.get("scenes") is Dictionary else {}
	var entry: Dictionary = AmbienceBed.scene_entry(scenes, scene_id)
	if entry.is_empty():
		_rain.silence(_numd(_amb_cfg, "fade_out_s", 1.5))
		return
	if _rain_player.stream == null:
		var s: AudioStream = AmbienceBed.load_loop(str(rain.get("stream", "")))
		if s == null:
			return
		_rain_player.stream = s
	_rain.reset_scale()
	_rain.request(float(entry["db"]), float(entry["muffle"]), _numd(_amb_cfg, "fade_s", 2.0))
	if not _rain_player.playing:
		_rain_player.play()
	_apply_rain()


## Eases the rain with a scene's own weather: [param intensity] 0 (no
## rain) to 1 (downpour), shaped by
## [code]balance.audio.ambience.rain.intensity_exponent[/code]. Reset to 1
## by the next scene that has rain.
func set_rain_intensity(intensity: float) -> void:
	_rain.set_scale(AmbienceBed.intensity_scale(intensity, _numd(_rain_cfg(), "intensity_exponent", 0.5)))


## The rain's current level in dB (before the bus volumes) and muffle, for
## evidence and tests: [code]{"db": float, "muffle": float, "playing": bool}[/code].
func rain_state() -> Dictionary:
	return {"db": _rain.volume_db(_amb_duck_db), "muffle": _rain.muffle,
		"playing": _rain_player != null and _rain_player.playing}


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
	if _rain_player != null:
		_rain_player.stop()
		_rain_player.stream = null


func _process(delta: float) -> void:
	var d: Dictionary = _cfg.get("duck", {}) if _cfg.get("duck") is Dictionary else {}
	_duck_db = _ease_duck(_duck_db, _ducks, delta, d)
	_amb_duck_db = _ease_duck(_amb_duck_db, _amb_ducks, delta, d)
	for deck: int in _xfade.step(delta):
		_decks[deck].stop()
		_decks[deck].stream = null
	_apply_levels()
	_rain.step(delta)
	if _rain_player.playing and not _rain.is_active():
		_rain_player.stop()
		_rain_player.stream = null
	_apply_rain()


# Moves a duck level towards the deepest held duck in [param held] with the
# data's attack (going down) or release (coming back).
static func _ease_duck(current: float, held: Dictionary, delta: float, d: Dictionary) -> float:
	var target: float = 0.0
	for v: float in held.values():
		target = minf(target, v)
	var t: float = float(d.get("attack_s", 0.25)) if target < current else float(d.get("release_s", 0.6))
	return target if t <= 0.0 else lerpf(current, target, 1.0 - exp(-delta / t))


func _apply_rain() -> void:
	if _rain_player == null:
		return
	_rain_player.volume_db = _rain.volume_db(_amb_duck_db)
	var idx: int = AudioServer.get_bus_index(RAIN_BUS)
	if idx == -1 or _rain_lowpass == null:
		return
	var rain: Dictionary = _rain_cfg()
	var muffled: bool = _rain.muffle > 0.001 and _rain_player.playing
	if AudioServer.is_bus_effect_enabled(idx, 0) != muffled:
		AudioServer.set_bus_effect_enabled(idx, 0, muffled)
	if muffled:
		_rain_lowpass.cutoff_hz = _rain.cutoff_hz(_numd(rain, "open_hz", 20000.0), _numd(rain, "muffled_hz", 750.0))


# The rain's sub-bus: it sends to Ambience (so the Ambience volume applies)
# through a low-pass that muffles the rain indoors (off in the open air).
func _build_rain_bus() -> void:
	var idx: int = AudioServer.get_bus_index(RAIN_BUS)
	if idx == -1:
		# Fallback only: the layout file defines this bus (see _ready).
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, RAIN_BUS)
		AudioServer.set_bus_send(idx, &"Ambience")
	if AudioServer.get_bus_effect_count(idx) > 0 and AudioServer.get_bus_effect(idx, 0) is AudioEffectLowPassFilter:
		_rain_lowpass = AudioServer.get_bus_effect(idx, 0) as AudioEffectLowPassFilter
	else:
		_rain_lowpass = AudioEffectLowPassFilter.new()
		_rain_lowpass.db = AudioEffectFilter.FILTER_12DB
		AudioServer.add_bus_effect(idx, _rain_lowpass, 0)
	AudioServer.set_bus_effect_enabled(idx, 0, false)


func _rain_cfg() -> Dictionary:
	return _amb_cfg.get("rain", {}) if _amb_cfg.get("rain") is Dictionary else {}


# The filter slope for 6, 12, 18 or 24 dB per octave (12 otherwise).
static func _slope(db_per_octave: int) -> AudioEffectFilter.FilterDB:
	match db_per_octave:
		6:
			return AudioEffectFilter.FILTER_6DB
		18:
			return AudioEffectFilter.FILTER_18DB
		24:
			return AudioEffectFilter.FILTER_24DB
	return AudioEffectFilter.FILTER_12DB


func _apply_levels() -> void:
	for d: int in _decks.size():
		if _xfade.deck_key(d).is_empty():
			continue
		var amp: float = _xfade.amplitude(d)
		_decks[d].volume_db = _deck_db[d] + _duck_db + linear_to_db(maxf(amp, 0.0001))


func _on_transition_started(id: StringName) -> void:
	_ducks.clear()
	_amb_ducks.clear()
	set_scene_ambience(id)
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


static func _numd(d: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = d.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback


func _default_kind() -> String:
	var rs: Node = get_node_or_null(^"/root/RunState")
	if rs == null:
		return ""
	var data: Variant = rs.get(&"data")
	if data is RunData:
		return str((data as RunData).node_state.get("kind", ""))
	return ""


func _default_act() -> int:
	var rs: Node = get_node_or_null(^"/root/RunState")
	if rs == null:
		return 1
	var data: Variant = rs.get(&"data")
	if data is RunData:
		return maxi(1, (data as RunData).act)
	return 1
