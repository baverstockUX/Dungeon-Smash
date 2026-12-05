extends Node
## Autoload `AudioDirector` (8 of 8): bus volumes, music and pooled SFX.
##
## Foundation stub: every call is safe when a cue or its file is missing (it
## plays nothing). Buses Music, SFX and Ambience are created at start when
## the project has no bus layout yet. Volumes are whole percentages 0 to 100
## (save-and-settings.md).
##
## Usage:
## [codeblock]
## AudioDirector.play_sfx(&"dice_roll")
## AudioDirector.play_music(&"tavern_theme")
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

## Cue lookup. Boot replaces it once data is loaded.
var cues: AudioCues = AudioCues.new(null)

var _music: AudioStreamPlayer
var _music_cue: StringName = &""
var _sfx: Array[AudioStreamPlayer] = []
var _next_sfx: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for bus: StringName in BUSES:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, &"Master")
	_music = AudioStreamPlayer.new()
	_music.bus = &"Music"
	add_child(_music)
	for i: int in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = &"SFX"
		add_child(p)
		_sfx.append(p)


## Points cue lookup at [param db] (boot, and after a data reload).
func use_data(db: GameDb) -> void:
	cues = AudioCues.new(db)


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


## Switches music to [param cue]. The same cue keeps playing. Missing cue:
## music stops. [param _crossfade_s] is reserved for the crossfade (not yet built).
func play_music(cue: StringName, _crossfade_s: float = 0.5) -> void:
	if cue == _music_cue and _music.playing:
		return
	_music_cue = cue
	var s: AudioStream = cues.stream(cue)
	_music.stop()
	if s == null:
		return
	_music.stream = s
	_music.volume_db = float(cues.entry(cue).get("volume_db", 0.0))
	_music.play()


## Stops the music.
func stop_music() -> void:
	_music_cue = &""
	_music.stop()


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
