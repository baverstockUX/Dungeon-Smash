class_name TavernView
extends Node2D
## The tavern hub (scene id [code]tavern[/code]; tavern-hub.md): the
## composition root that wires the rules ([TavernDirector], [FortuneSession],
## [Forge], [DialogueRunner], [StoryRecorder]) to the drawn room.
##
## A side-on room twice the screen's width with a following camera,
## firelight (CanvasModulate plus PointLight2Ds that breathe with the animated
## hearth and forge fires, [HearthFire]), rain on the
## windows, idle regulars, prompts at every station, the dialogue box and
## the service panels. The room changes with story progress: the rain eases,
## the clock creeps past midnight and dawn breaks after the Final Hand.
##
## This is the only tavern script that reads autoloads; every system it
## builds takes its dependencies injected.
##
## Debug arguments (debug builds only, after [code]--[/code]): see
## [method _read_demo_args]. Any of them runs on an in-memory profile and
## never saves.

enum Mode { WALK, TALK, PANEL, DESCEND }

const P = preload("res://src/meta/tavern/tavern_palette.gd")
## Art layers (manifest-environments.md, tavern): the back wall at scroll 1.0,
## the night road seen through its windows at about 0.15 behind it, and the
## dark beam and lantern silhouettes in front of everyone at about 1.25.
const NEAR_PATH: String = "res://assets/art/backgrounds/tavern/near.png"
const FAR_PATH: String = "res://assets/art/backgrounds/tavern/far.png"
const MID_PATH: String = "res://assets/art/backgrounds/tavern/mid.png"
const TILES_PATH: String = "res://assets/art/tiles/tavern/tiles.png"
## Where the old painted wall stopped. near.png is now opaque to the bottom
## (floorboards, hearth apron and rug from here to the walking line), so this
## only bounds the flat wall drawn when the art is missing.
const WALL_BOTTOM: float = 262.0
## Floor dressing from the tavern tileset (row 2 cells: 6 stool, 7 cask),
## kept clear of the stations so nobody stands inside a cask.
const FLOOR_DECOR: Array[Dictionary] = [
	{"x": 160.0, "cell": 7},
	{"x": 384.0, "cell": 6},
	{"x": 1120.0, "cell": 6},
]
## The tavern tileset's 32 x 32 props (manifest-environments.md, "Tileset
## layout", rows 10 to 13), standing on the walking line in the room's
## corners (tavern-hub.md, Layout): coat rack by the front door, the dog's
## bowl between bar and hearth, a round table by the fire, bucket and broom by
## the forge, crates beside the Tale board, a cask with a tray of tankards on
## it past the dresser, a spare stool at the end of the second bar. Each
## stands at least 30 px from any station so nobody stands inside one; they
## are drawn behind everyone and never collide. "on" stacks a prop on the
## named one. Used instead of [constant FLOOR_DECOR] when the atlas has them.
const FLOOR_PROPS: Array[Dictionary] = [
	{"id": "coat_rack", "x": 104.0},
	{"id": "dog_bowl", "x": 293.0},
	{"id": "round_table", "x": 399.0},
	{"id": "bucket_broom", "x": 552.0},
	{"id": "crates", "x": 626.0},
	{"id": "big_cask", "x": 750.0},
	{"id": "tankard_tray", "x": 750.0, "on": "big_cask"},
	{"id": "bar_stool", "x": 942.0},
]
## Visible height of a prop that others stand on, and the clear rows under a
## prop's feet (measured on the round 3 atlas: the cask's top is 2 px down,
## the tray's plank ends 4 px above its cell).
const PROP_STAND_PX: Dictionary = {"big_cask": 30, "crates": 30}
const PROP_FOOT_GAP_PX: Dictionary = {"tankard_tray": 4}
const PLAYER_SCENE: String = "res://src/gameplay/player/player.tscn"
const DIALOGUE_SCENE: String = "res://src/narrative/dialogue/dialogue_box.tscn"
const TOUCH_SCENE: String = "res://src/input/touch_controls.tscn"
const TILE_W: float = 640.0
## Window glass and the clock face in the painted background (one tile).
const WINDOWS: Array[Rect2] = [Rect2(42, 83, 43, 37), Rect2(548, 83, 44, 37)]
const CLOCK: Vector2 = Vector2(225, 52)
## Stations: layout against the painted art (x in world pixels, prompt height).
## "w" is the tap target's width for stations that are not people (the door,
## the board, the cellar door); a patron's target is their figure.
const STATIONS: Array[Dictionary] = [
	{"id": "front_door", "x": 53.0, "verb": "Try the front door", "height": 132.0, "w": 40.0},
	{"id": "mara", "x": 250.0, "verb": "Talk to Mara", "height": 84.0},
	{"id": "tobin", "x": 336.0, "verb": "Talk to Old Tobin", "height": 84.0},
	{"id": "hal", "x": 462.0, "verb": "Talk to Hal", "height": 84.0},
	{"id": "brenna", "x": 512.0, "verb": "Talk to Brenna", "height": 84.0},
	{"id": "tale_board", "x": 593.0, "verb": "Read the Tale board", "height": 104.0, "w": 48.0},
	{"id": "pip", "x": 820.0, "verb": "Talk to Pip", "height": 84.0},
	{"id": "ysolde", "x": 1026.0, "verb": "Talk to Ysolde", "height": 88.0},
	{"id": "cellar", "x": 1233.0, "verb": "Go down to the cellar", "height": 124.0, "w": 44.0},
]
## Patron services offered after a conversation: [label, action].
const SERVICES: Dictionary = {
	"mara": [["Choose who you are tonight", "background"]],
	"tobin": [["Hear Tonight's Tales", "tales"]],
	"brenna": [["Show me the forge", "forge"]],
	"ysolde": [["Roll for fortune", "fortune"], ["Ysolde's Blessing", "blessing"]],
	"pip": [["What's under the counter?", "pip"]],
}
## Light placements against near.png (manifest-environments.md, notes 1):
## position, scale, energy, colour key. The wall repeats every 640 px, so its
## hearth and five painted candles appear twice; the second forge is cold.
const LIGHTS: Array[Dictionary] = [
	{"pos": Vector2(367, 220), "scale": 2.4, "energy": 1.25, "colour": "hearth"},
	{"pos": Vector2(1007, 220), "scale": 2.4, "energy": 1.15, "colour": "hearth"},
	{"pos": Vector2(486, 215), "scale": 1.5, "energy": 1.0, "colour": "forge"},
	{"pos": Vector2(119, 90), "scale": 0.7, "energy": 0.7, "colour": "candle"},
	{"pos": Vector2(516, 97), "scale": 0.7, "energy": 0.7, "colour": "candle"},
	{"pos": Vector2(327, 142), "scale": 0.6, "energy": 0.6, "colour": "candle"},
	{"pos": Vector2(401, 141), "scale": 0.6, "energy": 0.6, "colour": "candle"},
	{"pos": Vector2(224, 202), "scale": 0.7, "energy": 0.65, "colour": "candle"},
	{"pos": Vector2(759, 90), "scale": 0.7, "energy": 0.7, "colour": "candle"},
	{"pos": Vector2(1156, 97), "scale": 0.7, "energy": 0.7, "colour": "candle"},
	{"pos": Vector2(967, 142), "scale": 0.6, "energy": 0.6, "colour": "candle"},
	{"pos": Vector2(1041, 141), "scale": 0.6, "energy": 0.6, "colour": "candle"},
	{"pos": Vector2(864, 202), "scale": 0.7, "energy": 0.65, "colour": "candle"},
	{"pos": Vector2(982, 262), "scale": 0.6, "energy": 0.45, "colour": "candle"},
	{"pos": Vector2(1233, 262), "scale": 0.9, "energy": 0.0, "colour": "door"},
]
## Animated fires over the painted ones ([HearthFire]): preset, the bottom
## centre of the flames against near.png, and the [constant LIGHTS] entry
## each one drives, so the light breathes with its flame. The wall repeats
## every 640 px, so the hearth burns twice; the second forge is cold.
const FIRES: Array[Dictionary] = [
	{"preset": "hearth", "pos": Vector2(370, 243), "light": 0},
	{"preset": "hearth", "pos": Vector2(1010, 243), "light": 1},
	{"preset": "forge", "pos": Vector2(486, 226), "light": 2},
]

var db: GameDb
var profile: ProfileData
var flags: FlagStore
var effects: EffectRegistry
var director: TavernDirector
var fortune: FortuneSession
var forge: Forge
var unlocks: Unlocks
var selector: LineSelector
var runner: DialogueRunner

var _cfg: Dictionary = {}
var _demo: Dictionary = {}
var _mode: Mode = Mode.WALK
var _player: Node2D
var _camera: Camera2D
var _patrons: Dictionary = {}
var _prompts: Dictionary = {}
var _near: String = ""
var _talking: String = ""
var _service_menu: Array = []
var _view: DialogueView
var _hud: TavernHud
var _overlay: CanvasLayer
var _fader: ColorRect
var _touch: Node
var _props_back: TavernProps
var _props_front: TavernProps
var _ambience: TavernAmbience
var _modulate: CanvasModulate
var _lights: Array[Dictionary] = []
var _fires: Array[HearthFire] = []
## The fires' crackle: one loop that follows the loudest fire.
var _fire_sound: PositionalAmbience
## Reduced motion: read when the room is built, then on every change.
var _motion_reduced: bool = false
var _cosmetic: RandomNumberGenerator
var _t: float = 0.0
var _flash: float = 0.0
var _selftest: TavernSelftest
var _room_w: float = 1280.0
var _floor_y: float = 304.0
## Tap to use (owner playtest 2026-12-06): balance.meta.tavern.tap.
var _tap_cfg: Dictionary = {}
var _walk := WalkToTarget.new()
var _walk_frame := PlayerInputFrame.new()
var _highlights: Dictionary = {}
var _marker: TapHighlight
var _hover: String = ""
var _focus: String = ""
## Touch affordances (pools of light, prompts a walk away) are on.
var _touch_ui: bool = false
## CSS px per viewport px for the finger minimum; 0 reads the live window.
var tap_css_scale: float = 0.0


func _ready() -> void:
	_read_demo_args()
	db = GameData.db
	effects = GameData.effects
	profile = _demo_profile() if _is_demo() else Profile.data
	flags = FlagStore.new(profile, db)
	flags.flag_changed.connect(func(f: String, v: Variant) -> void: Bus.flag_changed.emit(StringName(f), v))
	_cosmetic = Rng.streams.cosmetic() if Rng.streams != null else RandomNumberGenerator.new()
	_cfg = db.balance("meta").get("tavern", {})
	_room_w = _num("room_width_px", 1280.0)
	_floor_y = _num("floor_y", 304.0)
	_tap_cfg = _cfg.get("tap", {}) if _cfg.get("tap") is Dictionary else {}
	_walk.configure(_tap_cfg)
	_touch_ui = _touch_first()
	Bus.input_scheme_changed.connect(_on_scheme_changed)
	Bus.settings_changed.connect(_on_settings_changed)
	if not _is_demo():
		_record_last_run()
	director = TavernDirector.new(db, profile, flags)
	director.ensure_visit(_cosmetic)
	forge = Forge.new(db, profile, flags, effects)
	unlocks = Unlocks.new(db, flags)
	var d20 := D20.new(director.streams())
	d20.configure(db.balance("d20"))
	fortune = FortuneSession.new(db, profile.fortune, d20, forge.fortune_bonus(), db.balance_int("meta", "fortune.luck_start", 1), flags)
	selector = LineSelector.new(db, flags, profile.dialogue_history, _cosmetic)
	runner = DialogueRunner.new(db, flags, selector, effects)
	_build_room()
	_build_people()
	_build_ui()
	_refresh()
	_arrive()
	if _demo.has("shot"):
		_run_demo.call_deferred()
	elif _demo.has("autoplay"):
		_autoplay.call_deferred()
	elif _demo.has("selftest"):
		_selftest = TavernSelftest.new(self)
		_selftest.run.call_deferred()


func _exit_tree() -> void:
	if not _hover.is_empty():
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# --- Arrival ------------------------------------------------------------------

## Records the run that just ended (RunFlow already banked Embers, Hands and
## Tale completion; this writes the story flags the patrons react to).
func _record_last_run() -> void:
	var run: RunData = RunState.data
	if run == null or run.run_id <= 0 or run.status != RunData.STATUS_ENDED:
		return
	if RunState.flow != null and RunState.flow.has_method(&"credit_if_ended"):
		RunState.flow.credit_if_ended()
	var result: Dictionary = run.last_result
	var outcome: String = str(result.get("outcome", "death"))
	var killer: String = str(run.run_stats.get("killed_by", ""))
	var info: Dictionary = {"flow_recorded": true, "tale_completed": bool(result.get("tale_completed", false)),
		"tale_first": bool(result.get("first_tale_completion", false))}
	var summary: Dictionary = StoryRecorder.new(db, flags, profile, effects).record_run_end(run, outcome, killer, info)
	if bool(summary.get("recorded", false)):
		_save(&"tavern_arrival")


func _arrive() -> void:
	var returning: bool = not flags.get_string("last_run.result").is_empty()
	if returning and not _demo.has("quiet"):
		var tolls: int = db.balance_int("meta", "tavern.bell_tolls", 3)
		var gap: float = _num("bell_gap_s", 0.8)
		for i: int in tolls:
			get_tree().create_timer(gap * float(i)).timeout.connect(func() -> void: AudioDirector.play_sfx(&"tavern_bell"))
		var caption: String = TaleCaption.compose(db, flags)
		if not caption.is_empty():
			_hud.show_caption("\"%s\"  Old Tobin" % caption, _num("tale_caption_s", 5.0))
	if flags.get_int("runs_started") == 0 and profile.dialogue_history.is_empty():
		var g: String = _glyph()
		var text: String = "Walk with A and D or the arrows. Press %s to talk." % g
		if _touch_ui:
			text = "Tap someone to walk over and talk. Tap the floor to walk there."
		_hud.hint(text, _num("walk_hint_s", 6.0))


# --- Building the room ----------------------------------------------------------

func _build_room() -> void:
	var tiles: int = ceili(_room_w / TILE_W)
	_build_road(tiles)
	var near: Texture2D = _tex(NEAR_PATH)
	for i: int in tiles:
		if near != null:
			var s := Sprite2D.new()
			s.texture = near
			s.centered = false
			s.position = Vector2(TILE_W * float(i), 0)
			s.z_index = -10
			add_child(s)
		else:
			var r := ColorRect.new()
			r.color = P.W1
			r.position = Vector2(TILE_W * float(i), 0)
			r.size = Vector2(TILE_W, WALL_BOTTOM)
			r.z_index = -10
			add_child(r)
	if near == null:
		# Without the art the floor between the wall's footing and the boards
		# stays plain and hides the road layer below the wall. The painted
		# wall covers all of it.
		var planks := ColorRect.new()
		planks.color = P.W1
		planks.position = Vector2(0, WALL_BOTTOM)
		planks.size = Vector2(_room_w, 360.0 - WALL_BOTTOM)
		planks.z_index = -11
		add_child(planks)
	_build_floor()
	_ambience = TavernAmbience.new()
	_ambience.z_index = -4
	_ambience.rng = _cosmetic
	for i: int in tiles:
		for w: Rect2 in WINDOWS:
			_ambience.windows.append(Rect2(w.position + Vector2(TILE_W * float(i), 0), w.size))
	_ambience.clock_centre = CLOCK
	_ambience.streaks_per_window = db.balance_int("meta", "tavern.rain_streaks_per_window", 14)
	_ambience.rain_speed = _num("rain_speed", 260.0)
	_ambience.lightning_s = _vec("lightning_s", Vector2(40, 90))
	_ambience.lightning.connect(_on_lightning)
	add_child(_ambience)
	_props_back = TavernProps.new()
	_props_back.painted_board = near != null
	_props_back.z_index = -3
	add_child(_props_back)
	_props_front = TavernProps.new()
	_props_front.front = true
	_props_front.z_index = 2
	add_child(_props_front)
	var front: Texture2D = _tex(MID_PATH)
	if front != null:
		var par := Parallax2D.new()
		par.scroll_scale = Vector2(_num("foreground_scroll", 1.25), 1.0)
		par.repeat_size = Vector2(TILE_W, 0)
		par.repeat_times = tiles + 1
		par.z_index = 6
		var mid := Sprite2D.new()
		mid.texture = front
		mid.centered = false
		par.add_child(mid)
		add_child(par)
	_modulate = CanvasModulate.new()
	add_child(_modulate)
	var tex: Texture2D = _light_texture()
	for spec: Dictionary in LIGHTS:
		var l := PointLight2D.new()
		l.texture = tex
		l.position = spec["pos"]
		l.texture_scale = float(spec["scale"])
		l.energy = float(spec["energy"])
		l.color = {"hearth": P.H4, "forge": P.F4, "candle": P.H5, "door": P.H5}[spec["colour"]]
		l.blend_mode = Light2D.BLEND_MODE_ADD
		add_child(l)
		_lights.append({"light": l, "base": float(spec["energy"]), "phase": _cosmetic.randf() * TAU,
			"hz": _cosmetic.randf_range(_vec("fire_flicker_hz", Vector2(4, 8)).x, _vec("fire_flicker_hz", Vector2(4, 8)).y),
			"door": spec["colour"] == "door"})
	_build_fires()
	var floor_body := StaticBody2D.new()
	floor_body.collision_layer = PhysicsLayers.WORLD_SOLID
	floor_body.collision_mask = 0
	add_child(floor_body)
	_solid(floor_body, Rect2(-40, _floor_y, _room_w + 80, 60))
	_solid(floor_body, Rect2(-40, -200, 48, _floor_y + 260))
	_solid(floor_body, Rect2(_room_w - 8, -200, 48, _floor_y + 260))


## The hearth and forge fires ([constant FIRES]), each tied to its light.
## Knobs: balance.meta.tavern.fire.<preset>; reduced motion thins them.
func _build_fires() -> void:
	var fire_cfg: Dictionary = _cfg.get("fire", {}) if _cfg.get("fire") is Dictionary else {}
	var reduced: bool = _reduced_motion()
	_motion_reduced = reduced
	for spec: Dictionary in FIRES:
		var preset: String = spec["preset"]
		var f := HearthFire.new()
		f.setup(preset, fire_cfg.get(preset, {}) if fire_cfg.get(preset) is Dictionary else {}, reduced, _cosmetic)
		f.position = spec["pos"]
		# Over the wall (-10) and the floorboards (-9), behind props and people.
		f.z_index = -8
		add_child(f)
		_fires.append(f)
		var li: int = int(spec["light"])
		if li < _lights.size():
			var light: PointLight2D = _lights[li]["light"]
			_lights[li]["fire"] = f
			_lights[li]["home"] = light.position
			_lights[li]["scale"] = light.texture_scale


## Reduced motion: the settings' "reduce_motion" key when it exists, or the
## system's reduce-animation preference.
func _reduced_motion() -> bool:
	return HearthFire.reduced_motion_from(profile.effective_settings() if profile != null else {})


## Reduce motion toggled in Settings (the pause menu): the fires and the
## lights calm down or wake up at once.
func _on_settings_changed(key: StringName) -> void:
	if key != &"reduce_motion":
		return
	_motion_reduced = _reduced_motion()
	for f: HearthFire in _fires:
		f.set_reduced_motion(_motion_reduced)


## The fires' sound ([PositionalAmbience], balance.audio.ambience.fire): one
## loop on the Ambience bus for both hearths and the forge, as loud as the
## fire nearest the Newcomer, swelling a little with its crackle pops.
func _build_fire_sound() -> void:
	var amb: Dictionary = db.balance("audio").get("ambience", {}) if db.balance("audio").get("ambience") is Dictionary else {}
	var cfg: Dictionary = amb.get("fire", {}) if amb.get("fire") is Dictionary else {}
	var weights: Dictionary = cfg.get("weights_db", {}) if cfg.get("weights_db") is Dictionary else {}
	_fire_sound = PositionalAmbience.new()
	_fire_sound.name = "FireSound"
	_fire_sound.configure(cfg, AudioDirector, _player)
	add_child(_fire_sound)
	for i: int in _fires.size():
		var f: HearthFire = _fires[i]
		var w: Variant = weights.get(str(FIRES[i]["preset"]), 0.0)
		var idx: int = _fire_sound.add_source(f, float(w) if (w is float or w is int) else 0.0)
		f.crackled.connect(_fire_sound.crackle.bind(idx))
	_fire_sound.start(AmbienceBed.load_loop(str(cfg.get("stream", ""))), float(cfg.get("fade_in_s", 2.0)))


## The night road behind the wall (seen only through the window glass),
## or flat night blue when the art is missing.
func _build_road(tiles: int) -> void:
	var road: Texture2D = _tex(FAR_PATH)
	if road == null:
		var r := ColorRect.new()
		r.color = P.C1
		r.size = Vector2(_room_w, WALL_BOTTOM)
		r.z_index = -12
		add_child(r)
		return
	var par := Parallax2D.new()
	par.scroll_scale = Vector2(_num("road_scroll", 0.15), 1.0)
	par.repeat_size = Vector2(TILE_W, 0)
	par.repeat_times = tiles + 1
	par.z_index = -12
	var s := Sprite2D.new()
	s.texture = road
	s.centered = false
	par.add_child(s)
	add_child(par)


## Floorboards along the walking line from the tavern tileset (the blob
## terrain when the atlas ships it, else row 0 tops over row 1 fills) and the
## 32 px props, or the old 16 px stools and casks on an older atlas; nothing
## over the plain plank colour when the tileset is missing. The boards start
## exactly on the walking line, over the painted floor of near.png below it,
## and sit behind every character (z -9 against the wall's -10).
func _build_floor() -> void:
	var atlas: Texture2D = _tex(TILES_PATH)
	if atlas == null or atlas.get_width() < 128 or atlas.get_height() < 48:
		return
	var floor_tiles := TavernFloor.new()
	floor_tiles.atlas = atlas
	floor_tiles.floor_y = _floor_y
	floor_tiles.width = _room_w
	var terrain: BlobTerrain = BlobTerrain.load_biome("tavern")
	if terrain != null and atlas.get_height() >= int(TavernFloor.CELL) * (terrain.last_row + 1):
		floor_tiles.blob = terrain
	floor_tiles.props = floor_props(terrain.props if terrain != null else {}, atlas.get_size())
	if floor_tiles.props.is_empty():
		floor_tiles.decor = FLOOR_DECOR
	floor_tiles.z_index = -9
	add_child(floor_tiles)


## [constant FLOOR_PROPS] resolved against the atlas prop table
## [param rects] (id -> Rect2i): only props whose rect lies inside an atlas
## of [param atlas_size]. A stacked prop is lifted so its feet rest on the
## top of the one under it: [constant PROP_STAND_PX] of the base less
## [constant PROP_FOOT_GAP_PX] of the prop itself.
static func floor_props(rects: Dictionary, atlas_size: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var bounds := Rect2i(Vector2i.ZERO, atlas_size)
	for spec: Dictionary in FLOOR_PROPS:
		var id: String = spec["id"]
		if not rects.has(id) or not bounds.encloses(rects[id] as Rect2i):
			continue
		var lift: float = 0.0
		var base: String = str(spec.get("on", ""))
		if not base.is_empty():
			if not rects.has(base):
				continue
			lift = float(PROP_STAND_PX.get(base, (rects[base] as Rect2i).size.y)) - float(PROP_FOOT_GAP_PX.get(id, 0))
		out.append({"id": id, "x": float(spec["x"]), "rect": rects[id], "lift": lift})
	return out


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _solid(body: StaticBody2D, r: Rect2) -> void:
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	cs.shape = shape
	cs.position = r.get_center()
	body.add_child(cs)


static func _light_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.55))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t


func _build_people() -> void:
	var bob_hz: Vector2 = _vec("bob_hz", Vector2(0.35, 0.6))
	for st: Dictionary in STATIONS:
		var id: String = st["id"]
		if not _is_patron(id):
			continue
		# Tobin plays the tavern's tune on his lute (src/audio, PositionalMusic).
		var p: PatronView = LutePlayer.new() if id == "tobin" else PatronView.new()
		p.patron_id = id
		p.position = Vector2(float(st["x"]), _floor_y - (4.0 if id == "ysolde" else 0.0))
		p.bob_px = _num("bob_px", 1.5)
		p.bob_hz = _cosmetic.randf_range(bob_hz.x, bob_hz.y)
		p.rng = _cosmetic
		p.notice_px = _num("pip_notice_px", 96.0)
		match id:
			"brenna":
				p.idle_every_s = _vec("brenna_strike_s", Vector2(6, 10))
			"ysolde":
				p.idle_every_s = _vec("ysolde_throw_s", Vector2(12, 20))
			"mara":
				p.idle_every_s = _vec("mara_glance_s", Vector2(8, 14))
			"pip":
				p.patrol_min_x = 770.0
				p.patrol_max_x = 920.0
				p.patrol_speed = _num("pip_patrol_speed", 40.0)
				p.patrol_pause_s = _vec("pip_pause_s", Vector2(2, 4))
		p.idle_action.connect(_on_idle_action)
		add_child(p)
		_patrons[id] = p
	for gx: float in [676.0, 712.0]:
		var ghost := PatronView.new()
		ghost.patron_id = "ghost"
		ghost.ghostly = true
		ghost.position = Vector2(gx, _floor_y - 2.0)
		ghost.bob_px = _num("bob_px", 1.5)
		ghost.rng = _cosmetic
		ghost.set_meta(&"ghost", true)
		add_child(ghost)
		_patrons["ghost_%d" % int(gx)] = ghost
	_player = _make_player()
	_player.position = Vector2(_spawn_x(), _floor_y)
	_player.z_index = 3
	add_child(_player)
	if _player is PlayerBody:
		(_player as PlayerBody).setup(RunData.new(), db, Rng.streams, {})
	for p: Node in _patrons.values():
		(p as PatronView).watch = _player
	if _patrons.get("tobin") is LutePlayer:
		(_patrons["tobin"] as LutePlayer).setup_music(db.balance("audio").get("lute", {}), AudioDirector, _player,
			AudioDirector.cues.stream(&"music_tavern"), float(AudioDirector.cues.entry(&"music_tavern").get("volume_db", 0.0)))
	_build_fire_sound()
	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_right = int(_room_w)
	_camera.limit_top = 0
	_camera.limit_bottom = 360
	_camera.position_smoothing_enabled = true
	_camera.position_smoothing_speed = _num("camera_smoothing", 6.0)
	_camera.position = Vector2(_player.position.x, 180)
	add_child(_camera)
	_camera.make_current()
	_camera.reset_smoothing.call_deferred()
	for st: Dictionary in STATIONS:
		var pr := InteractionPrompt.new()
		pr.position = Vector2(float(st["x"]), _floor_y - float(st["height"]))
		pr.z_index = 8
		add_child(pr)
		_prompts[st["id"]] = pr
		var hl := TapHighlight.new()
		hl.position = Vector2(float(st["x"]), _floor_y + 1.0)
		hl.radius_x = maxf(16.0, float(st.get("w", float(PixelFigures.W))) * 0.5)
		hl.z_index = -2
		add_child(hl)
		_highlights[st["id"]] = hl
	_marker = TapHighlight.new()
	_marker.marker = true
	_marker.visible = false
	_marker.z_index = -2
	add_child(_marker)


func _make_player() -> Node2D:
	if ResourceLoader.exists(PLAYER_SCENE):
		var scene := load(PLAYER_SCENE) as PackedScene
		if scene != null:
			var node: Node = scene.instantiate()
			if node is PlayerBody:
				(node as PlayerBody).hub_mode = true
				return node as PlayerBody
			node.free()
	var w := TavernWalker.new()
	w.speed = _num("walker_speed", 300.0)
	w.accel = _num("walker_accel", 2400.0)
	w.jump_velocity = _num("walker_jump_velocity", 670.0)
	w.gravity = _num("walker_gravity", 1960.0)
	return w


func _build_ui() -> void:
	_hud = TavernHud.new()
	add_child(_hud)
	# Added before the dialogue box and panels so their own Esc handling
	# (later siblings see input first) wins while they are open.
	if not _is_demo():
		PauseMenu.attach(self)
	profile.embers_changed.connect(func(total: int) -> void: _hud.set_embers(total))
	_view = load(DIALOGUE_SCENE).instantiate() as DialogueView
	_view.chars_per_second = float(db.balance_int("meta", "dialogue.text_speed_cps", 40))
	_view.blip_every = db.balance_int("meta", "dialogue.blip_every_chars", 3)
	_view.slide_s = db.balance_float("meta", "dialogue.letterbox_s", 0.25)
	add_child(_view)
	_view.advanced.connect(_on_view_advanced)
	_view.line_completed.connect(_on_line_completed)
	_view.cancelled.connect(_end_talk)
	_view.choice_made.connect(_on_choice)
	_view.blip.connect(func(speaker: String) -> void: AudioDirector.play_sfx(StringName("blip_" + speaker)))
	_overlay = CanvasLayer.new()
	_overlay.layer = 21
	add_child(_overlay)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 30
	add_child(fade_layer)
	_fader = ColorRect.new()
	_fader.color = Color(P.N1, 0.0)
	_fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_fader)
	if ResourceLoader.exists(TOUCH_SCENE):
		_touch = load(TOUCH_SCENE).instantiate()
		add_child(_touch)
		var tc: Node = _touch.get_node_or_null("TouchControls")
		if tc != null and tc.has_method(&"setup"):
			tc.call(&"setup", db.controls().get("touch", {}), profile.effective_settings())
		if tc != null and tc.has_method(&"set_hidden_actions"):
			# The hub has no fighting and no map: walk, jump and pause only.
			tc.call(&"set_hidden_actions", PackedStringArray(_tap_cfg.get("hidden_touch_buttons", ["attack", "heavy", "dash", "cast", "use_item", "map"])))


# --- Per frame ------------------------------------------------------------------

func _process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta * 3.0)
	_flicker()
	_follow_camera()
	_update_prompts()


## Drives a tap-to-walk: the hero's scripted stick for this tick, then the
## station is used on arrival. Any movement input of the player's own cancels.
func _physics_process(delta: float) -> void:
	if not _walk.is_walking():
		return
	if _mode != Mode.WALK:
		_end_walk()
		return
	if _patrons.has(_walk.target_id):
		_walk.retarget_x(_station_x(_walk.target_id))
	var intent: Dictionary = _walk.step(_player.position.x, delta, _manual_move())
	match _walk.state:
		WalkToTarget.State.WALKING:
			_walk_frame.move_x = float(intent["move_x"])
			_walk_frame.jump_held = bool(intent["jump_held"])
			_walk_frame.jump_pressed = _walk_frame.jump_pressed or bool(intent["jump"])
		WalkToTarget.State.ARRIVED:
			var id: String = _walk.target_id
			_end_walk()
			if not id.is_empty():
				_interact(id)
		_:
			_end_walk()


func _flicker() -> void:
	var pct: float = _num("fire_flicker_pct", 0.15) * (0.4 if _motion_reduced else 1.0)
	var ready_glow: float = 1.0 if director.door_open(fortune) else 0.0
	for l: Dictionary in _lights:
		var light: PointLight2D = l["light"]
		if l.get("fire") is HearthFire:
			# Fire lights follow their flame's smoothed level: they brighten,
			# rise and sway with it instead of jittering.
			var fire: HearthFire = l["fire"]
			var lv: float = fire.level()
			light.energy = maxf(0.0, float(l["base"]) * lv + _flash * 0.4)
			light.position = (l["home"] as Vector2) + fire.light_offset()
			light.texture_scale = float(l["scale"]) * (0.96 + 0.04 * lv)
			continue
		var ph: float = float(l["phase"])
		var hz: float = float(l["hz"])
		var wobble: float = sin(_t * hz + ph) * 0.6 + sin(_t * hz * 2.3 + ph * 1.7) * 0.4
		var base: float = float(l["base"])
		if bool(l["door"]):
			base = ready_glow * 0.9
		light.energy = maxf(0.0, base * (1.0 + pct * wobble) + _flash * 0.4)
	var amb: Color = _ambient()
	_modulate.color = amb.lerp(P.C6, _flash * 0.35)
	for f: HearthFire in _fires:
		f.tint = _modulate.color


func _follow_camera() -> void:
	var facing: int = 1
	if _player.has_method(&"facing"):
		facing = int(_player.call(&"facing"))
	var look: float = _num("camera_lookahead_px", 64.0) * float(facing)
	_camera.position = Vector2(clampf(_player.position.x + look, 320.0, _room_w - 320.0), 180.0)


func _update_prompts() -> void:
	var best: String = ""
	if _mode == Mode.WALK:
		best = _nearest_station(_num("interact_range_px", 48.0))
	if best != _near:
		_near = best
		_set_touch_interact(not best.is_empty())
	_focus = focus_station()
	var g: String = _glyph()
	for st: Dictionary in STATIONS:
		var id: String = st["id"]
		var pr: InteractionPrompt = _prompts[id]
		var x: float = _station_x(id)
		pr.set_text(_verb(id, str(st["verb"])), "Click" if id == _hover and id != _near and not _touch_ui else g)
		# Keep the whole label inside the room (the front door hugs the wall).
		var half: float = pr.rect().size.x * 0.5 + 4.0
		pr.position.x = clampf(x, half, maxf(half, _room_w - half))
		pr.show_prompt(id == _focus, id == _near)
		var hl: TapHighlight = _highlights[id]
		hl.position.x = x
		var level: int = 0
		if _mode == Mode.WALK and _station_active(id):
			if id == _focus and (_touch_ui or id == _hover):
				level = 2
			elif _touch_ui:
				level = 1
		hl.level = level


## The station whose prompt shows: the one in reach; on touch, else the
## one being walked to, else the nearest within the touch prompt range;
## with a mouse, the hovered one wins.
func focus_station() -> String:
	if _mode != Mode.WALK:
		return ""
	if not _hover.is_empty() and _station_active(_hover):
		return _hover
	if _walk.is_walking() and not _walk.target_id.is_empty():
		return _walk.target_id
	if not _near.is_empty() or not _touch_ui:
		return _near
	return _nearest_station(_tap_num("prompt_range_px", 160.0))


## The active station nearest the Newcomer within [param range_px], or "".
func _nearest_station(range_px: float) -> String:
	var best: String = ""
	var best_d: float = range_px
	for st: Dictionary in STATIONS:
		var id: String = st["id"]
		if not _station_active(id):
			continue
		var d: float = absf(_station_x(id) - _player.position.x)
		if d <= best_d:
			best_d = d
			best = id
	return best


func _unhandled_input(event: InputEvent) -> void:
	if _mode != Mode.WALK:
		return
	if event.is_action_pressed(&"interact") and not _near.is_empty():
		get_viewport().set_input_as_handled()
		_end_walk()
		_interact(_near)
	elif TapTargeting.is_hover(event):
		_set_hover(station_at(_event_point(event)))
	elif TapTargeting.is_tap_press(event):
		get_viewport().set_input_as_handled()
		tap_at(_event_point(event))


# --- Tap to use (owner playtest 2026-12-06) ---------------------------------------

## A finger or a click landed on [param world] (world px). On a station:
## use it now if the Newcomer is in reach, else walk there and use it on
## arrival. On bare floor: walk there (balance tap.floor_walk). Returns the
## station tapped, or "" for the floor.
func tap_at(world: Vector2) -> String:
	if _mode != Mode.WALK:
		return ""
	var id: String = station_at(world)
	if id.is_empty():
		if bool(_tap_cfg.get("floor_walk", true)):
			var margin: float = _tap_num("floor_margin_px", 16.0)
			var x: float = clampf(world.x, margin, _room_w - margin)
			if _walk.start("", x, _player.position.x, _tap_num("floor_arrive_px", 6.0)) == WalkToTarget.State.WALKING:
				_begin_walk()
				_marker.position = Vector2(x, _floor_y + 1.0)
				_marker.ping()
			else:
				_end_walk()
		return ""
	_press_feedback(id)
	if _walk.start(id, _station_x(id), _player.position.x, _num("interact_range_px", 48.0)) == WalkToTarget.State.ARRIVED:
		_end_walk()
		_interact(id)
	else:
		_begin_walk()
	return id


## The active station whose tap target holds [param world], or "".
func station_at(world: Vector2) -> String:
	return TapTargeting.pick(world, tap_targets())


## Every active station's tap target (see [TapTargeting]): the patron's
## figure, or the station's width up to its prompt, merged with the prompt
## when it shows, padded, and grown to the finger minimum.
func tap_targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var min_px: float = min_tap_px()
	var pad: float = _tap_num("pad_px", 4.0)
	for st: Dictionary in STATIONS:
		var id: String = st["id"]
		if not _station_active(id):
			continue
		var x: float = _station_x(id)
		var body: Rect2
		if _patrons.has(id):
			body = (_patrons[id] as PatronView).body_rect()
		else:
			var w: float = float(st.get("w", 40.0))
			var h: float = float(st["height"])
			body = Rect2(x - w * 0.5, _floor_y - h, w, h)
		var pr: InteractionPrompt = _prompts[id]
		var label: Rect2 = pr.rect() if pr.is_shown() else Rect2()
		out.append(TapTargeting.target(id, body, Vector2(x, _floor_y), min_px, label, pad))
	return out


## The finger minimum (balance tap.min_target_css_px) in world px.
func min_tap_px() -> float:
	var s: float = tap_css_scale if tap_css_scale > 0.0 else TapTargeting.live_css_scale()
	var zoom: float = maxf(get_viewport().get_canvas_transform().get_scale().x, 0.01) if is_inside_tree() else 1.0
	return TapTargeting.min_target_px(_tap_num("min_target_css_px", TapTargeting.MIN_TARGET_CSS), s) / zoom


## True while the Newcomer is walking to a tap.
func is_tap_walking() -> bool:
	return _walk.is_walking()


## The station a tap-walk is heading for ("" for floor or none).
func tap_walk_target() -> String:
	return _walk.target_id if _walk.is_walking() else ""


func _begin_walk() -> void:
	_walk_frame.clear()
	if &"scripted_input" in _player:
		_player.set(&"scripted_input", _walk_frame)


func _end_walk() -> void:
	_walk_frame.clear()
	if &"scripted_input" in _player and _player.get(&"scripted_input") == _walk_frame:
		_player.set(&"scripted_input", null)
	if _walk.state != WalkToTarget.State.IDLE:
		_walk.reset()


## Any movement input of the player's own (keys, stick, the touch pad).
func _manual_move() -> bool:
	return absf(Input.get_axis(&"move_left", &"move_right")) > 0.0 \
		or Input.is_action_pressed(&"jump") or Input.is_action_pressed(&"move_down")


func _press_feedback(id: String) -> void:
	var peak: float = _tap_num("pulse_scale", 1.12)
	var secs: float = _tap_num("pulse_s", 0.18)
	if _patrons.has(id):
		(_patrons[id] as PatronView).pulse(peak, secs)
	(_prompts[id] as InteractionPrompt).pulse(peak, secs)
	(_highlights[id] as TapHighlight).flash()
	AudioDirector.play_sfx(&"ui_tick")


func _set_hover(id: String) -> void:
	if id == _hover:
		return
	_hover = id
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if not id.is_empty() else Input.CURSOR_ARROW)


func _event_point(event: InputEvent) -> Vector2:
	var local: InputEvent = make_input_local(event)
	var p: Variant = local.get(&"position")
	return p if p is Vector2 else Vector2.ZERO


func _on_scheme_changed(scheme: StringName) -> void:
	_touch_ui = scheme == InputService.SCHEME_TOUCH
	if _touch_ui:
		_set_hover("")


func _touch_first() -> bool:
	if SceneRouter.input_service != null and SceneRouter.input_service.scheme == InputService.SCHEME_TOUCH:
		return true
	return DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args()


func _tap_num(key: String, fallback: float) -> float:
	var v: Variant = _tap_cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback


# --- Interaction ----------------------------------------------------------------

func _interact(id: String) -> void:
	if _mode != Mode.WALK or not _station_active(id):
		return
	match id:
		"front_door":
			_front_door()
		"tale_board":
			_open_panel("tales")
		"cellar":
			_cellar()
		_:
			_talk(id)


func _talk(id: String) -> void:
	_set_mode(Mode.TALK)
	_talking = id
	var p: PatronView = _patrons.get(id)
	if p != null:
		p.hold(true)
		p.face_x(_player.position.x)
	_hud.set_quiet(true)
	_present(runner.start(id))


func _present(line: Dictionary) -> void:
	if line.is_empty():
		_after_talk()
		return
	_view.show_line(line)


func _on_line_completed() -> void:
	runner.complete_current()
	_refresh()


func _on_view_advanced() -> void:
	if _mode != Mode.TALK or not _service_menu.is_empty():
		return
	var cur: Dictionary = runner.current()
	var choices: Array = cur.get("choices", [])
	if not choices.is_empty():
		_view.show_choices(choices)
		return
	_present(runner.advance())


func _on_choice(index: int) -> void:
	if not _service_menu.is_empty():
		var picked: Array = _service_menu[index] if index < _service_menu.size() else []
		_service_menu = []
		if picked.size() > 1 and str(picked[1]) != "leave":
			var action: String = str(picked[1])
			_close_talk()
			_open_panel(action)
		else:
			_end_talk()
		return
	_present(runner.choose(index))


func _after_talk() -> void:
	var services: Array = []
	for s: Array in SERVICES.get(_talking, []):
		if s[1] == "blessing" and forge.items("ysolde").filter(func(e: Dictionary) -> bool: return forge.state(str(e["id"])) != Forge.HIDDEN).is_empty():
			continue
		services.append(s)
	if services.is_empty():
		_end_talk()
		return
	services.append(["Goodbye", "leave"])
	_service_menu = services
	var labels: Array = []
	for s: Array in services:
		labels.append(s[0])
	_view.show_choices(labels)


func _close_talk() -> void:
	runner.close()
	_view.close()
	_service_menu = []
	var p: PatronView = _patrons.get(_talking)
	if p != null:
		p.hold(false)
	_talking = ""
	_hud.set_quiet(false)


func _end_talk() -> void:
	if _mode != Mode.TALK:
		return
	_close_talk()
	_set_mode(Mode.WALK)
	_refresh()
	_save(&"dialogue")


func _open_panel(kind: String) -> TavernPanel:
	var panel: TavernPanel = null
	match kind:
		"background":
			var bp := BackgroundPanel.new(unlocks, flags.get_string("background"))
			bp.chosen.connect(func(bg: String) -> void:
				director.choose_background(bg)
				_hud.bark(_pick_line("background_barks", "Mara nods. \"That'll do. Nobody goes down nameless.\""))
				_refresh())
			panel = bp
		"tales":
			var tp := TalePanel.new(db, flags, director.offer(), director.chosen_tale())
			tp.chosen.connect(func(tale: String) -> void:
				director.choose_tale(tale)
				_refresh())
			panel = tp
		"forge":
			var fp := ForgePanel.new(forge, profile, "brenna")
			fp.purchased.connect(func(_item: String) -> void:
				AudioDirector.play_sfx(&"forge_buy")
				_refresh())
			panel = fp
		"blessing":
			var yp := ForgePanel.new(forge, profile, "ysolde")
			yp.purchased.connect(func(_item: String) -> void: _refresh())
			panel = yp
		"fortune":
			var fo := FortunePanel.new(fortune, FortuneTable.new(db), _cosmetic)
			fo.tumble_s = db.balance_float("meta", "fortune.tumble_s", 1.2)
			fo.bounces = db.balance_int("meta", "fortune.bounces", 3)
			fo.face_flicker_hz = db.balance_float("meta", "fortune.face_flicker_hz", 14.0)
			fo.knocked.connect(func() -> void: AudioDirector.play_sfx(&"dice_knock"))
			fo.settled.connect(func(_r: Dictionary) -> void:
				_refresh()
				_save(&"fortune"))
			panel = fo
		"pip":
			var pp := PipPanel.new(director, db, profile, unlocks)
			pp.bought.connect(func(_item: String) -> void: _refresh())
			panel = pp
	if panel == null:
		return null
	_set_mode(Mode.PANEL)
	_hud.set_quiet(true)
	_overlay.add_child(panel)
	panel.closed.connect(_on_panel_closed)
	panel.popup()
	return panel


func _on_panel_closed() -> void:
	_hud.set_quiet(false)
	_set_mode(Mode.WALK)
	_refresh()
	_save(&"tavern")


func _front_door() -> void:
	var tries: int = flags.add("front_door_tries", 1)
	var barks: Array = _cfg.get("front_door_barks", [])
	if not barks.is_empty():
		_hud.bark(str(barks[(tries - 1) % barks.size()]))
	AudioDirector.play_sfx(&"door_rattle")


func _cellar() -> void:
	var missing: Array[String] = director.missing(fortune)
	if not missing.is_empty():
		var barks: Dictionary = _cfg.get("door_barks", {})
		_hud.bark(str(barks.get(missing[0], "Not yet.")))
		return
	_descend()


func _descend() -> void:
	_set_mode(Mode.DESCEND)
	AudioDirector.play_sfx(&"cellar_door")
	var dur: float = _num("descend_s", 1.2)
	if _patrons.get("tobin") is LutePlayer:
		(_patrons["tobin"] as LutePlayer).fade_music(dur)
	var tw := create_tween()
	tw.tween_property(_player, "position:x", _station_x("cellar"), dur * 0.4)
	tw.parallel().tween_property(_fader, "color:a", 1.0, dur)
	tw.tween_callback(_start_run)


func _start_run() -> void:
	if _is_demo():
		return
	var options: Dictionary = director.descend(fortune)
	if options.is_empty():
		_set_mode(Mode.WALK)
		_fader.color.a = 0.0
		return
	var meta := MetaRunStart.new(db, profile, flags, effects)
	var opts: Dictionary = meta.flow_options(options)
	RunState.flow.start_run(opts)
	meta.apply_extras(RunState.data, opts, Rng.streams)
	_save(&"run_start")
	if _demo.has("autoplay"):
		_autoplay_report()
		return
	SceneRouter.go(&"run_map")


# --- State and look -------------------------------------------------------------

func _set_mode(m: Mode) -> void:
	_mode = m
	AudioDirector.duck(&"dialogue", m == Mode.TALK)
	var locked: bool = m != Mode.WALK
	if locked:
		_end_walk()
		_set_hover("")
	if _player.has_method(&"set_locked"):
		_player.call(&"set_locked", locked)
	if locked and SceneRouter.input_service != null:
		SceneRouter.input_service.release_all()
	if locked:
		_set_touch_interact(false)
	_suppress_touch_pad(locked)


func _refresh() -> void:
	var hands: int = flags.get_int("hands_won")
	var dawn: bool = flags.get_bool("final_hand_won")
	var rain: Array = _cfg.get("rain_intensity_by_hands", [1.0])
	var minutes: Array = _cfg.get("clock_minutes_by_hands", [57])
	_ambience.rain_intensity = 0.0 if dawn else float(rain[clampi(hands, 0, rain.size() - 1)])
	# The rain heard through the windows eases with the rain seen on them.
	AudioDirector.set_rain_intensity(_ambience.rain_intensity)
	_ambience.clock_minutes = int(minutes[clampi(hands, 0, minutes.size() - 1)])
	_ambience.dawn = dawn
	_ambience.clock_running = dawn or hands >= db.balance_int("meta", "tavern.clock_starts_hands", 2)
	_ambience.predawn = not dawn and hands >= db.balance_int("meta", "tavern.predawn_hands", 3)
	var ghosts: bool = hands >= db.balance_int("meta", "tavern.ghosts_min_hands", 1)
	for key: String in _patrons:
		var p: PatronView = _patrons[key]
		if p.has_meta(&"ghost"):
			p.visible = ghosts
		elif key == "hal":
			p.visible = _station_active("hal")
		if not p.has_meta(&"ghost") and p.visible:
			p.set_fresh(selector.has_fresh_line(key))
	var offer: Array = director.offer()
	var drawn: Array = profile.unlocked(StoryRecorder.DRAWN)
	_props_back.tale_notes = offer.size()
	_props_back.tale_chosen = offer.find(director.chosen_tale())
	_props_back.tale_new.clear()
	for i: int in offer.size():
		if not drawn.has(str(offer[i])):
			_props_back.tale_new.append(i)
	_props_back.hands = hands
	_props_back.card = hands >= db.balance_int("meta", "tavern.card_hands", 3)
	_props_back.door_ready = director.door_open(fortune)
	_props_back.queue_redraw()
	_props_front.ghosts = ghosts
	_props_front.queue_redraw()
	var done: Array[bool] = [not flags.get_string("background").is_empty(), not director.chosen_tale().is_empty(), fortune.has_result()]
	_hud.set_checks(done)
	_hud.set_embers(profile.embers)


func _ambient() -> Color:
	if flags.get_bool("final_hand_won"):
		return _colour(_cfg.get("ambient_dawn", [0.95, 0.88, 0.78]))
	var list: Array = _cfg.get("ambient_by_hands", [[0.42, 0.33, 0.36]])
	return _colour(list[clampi(flags.get_int("hands_won"), 0, list.size() - 1)])


func _on_lightning() -> void:
	_flash = 1.0
	get_tree().create_timer(_cosmetic.randf_range(0.6, 1.6)).timeout.connect(func() -> void: AudioDirector.play_sfx(&"thunder"))


func _on_idle_action(id: String) -> void:
	match id:
		"brenna":
			AudioDirector.play_sfx(&"anvil_strike")
			# A pump of the bellows: the forge roars with the strike.
			for f: HearthFire in _fires:
				if str(f.cfg.get("bed", "")) == "coals":
					f.flare(0.6)
			_sparks(Vector2(_station_x("brenna") - 14.0, _floor_y - 50.0))
		"ysolde":
			AudioDirector.play_sfx(&"dice_rattle")


func _sparks(at: Vector2) -> void:
	var s := CPUParticles2D.new()
	s.position = at
	s.z_index = 4
	s.one_shot = true
	s.amount = 10
	s.lifetime = 0.45
	s.explosiveness = 1.0
	s.direction = Vector2(0, -1)
	s.spread = 70.0
	s.initial_velocity_min = 40.0
	s.initial_velocity_max = 90.0
	s.gravity = Vector2(0, 260)
	s.color = P.H5
	add_child(s)
	s.emitting = true
	get_tree().create_timer(1.0).timeout.connect(s.queue_free)


## The touch Use button. In the tavern a tap on the station itself does the
## same with a far larger target, so the button stays hidden unless
## balance tap.use_button asks for it.
func _set_touch_interact(on: bool) -> void:
	if _touch == null:
		return
	var tc: Node = _touch.get_node_or_null("TouchControls")
	if tc != null and tc.has_method(&"set_action_shown"):
		tc.call(&"set_action_shown", &"interact", on and bool(_tap_cfg.get("use_button", false)))


## Hides the touch pad while a conversation or a panel owns the screen.
func _suppress_touch_pad(on: bool) -> void:
	if _touch == null:
		return
	var tc: Node = _touch.get_node_or_null("TouchControls")
	if tc != null and tc.has_method(&"set_suppressed"):
		tc.call(&"set_suppressed", on)


# --- Helpers ----------------------------------------------------------------------

func _is_patron(id: String) -> bool:
	return id in ["mara", "tobin", "hal", "brenna", "pip", "ysolde"]


func _station_active(id: String) -> bool:
	if id == "hal":
		return flags.get_bool("brenna_brother_found")
	return true


func _station_x(id: String) -> float:
	if _patrons.has(id):
		return (_patrons[id] as Node2D).position.x
	for st: Dictionary in STATIONS:
		if st["id"] == id:
			return float(st["x"])
	return 0.0


func _verb(id: String, fallback: String) -> String:
	if id == "cellar" and not director.door_open(fortune):
		return "The cellar door"
	return fallback


func _glyph() -> String:
	if _touch_ui:
		return "Tap"
	var scheme: StringName = SceneRouter.input_service.scheme if SceneRouter.input_service != null else &"keyboard_mouse"
	match scheme:
		InputService.SCHEME_GAMEPAD:
			return "Up"
		InputService.SCHEME_TOUCH:
			return "Tap"
	return "E"


func _spawn_x() -> float:
	if _demo.has("x"):
		return float(_demo["x"])
	if flags.get_string("last_run.result").is_empty():
		return _num("spawn_x", 64.0)
	return _num("return_x", 176.0)


func _pick_line(key: String, fallback: String) -> String:
	var v: Variant = _cfg.get(key, [])
	if v is Array and not (v as Array).is_empty():
		return str((v as Array)[_cosmetic.randi() % (v as Array).size()])
	return fallback


func _num(key: String, fallback: float) -> float:
	var v: Variant = _cfg.get(key, fallback)
	return float(v) if (v is float or v is int) else fallback


func _vec(key: String, fallback: Vector2) -> Vector2:
	var v: Variant = _cfg.get(key, [])
	if v is Array and (v as Array).size() >= 2:
		return Vector2(float(v[0]), float(v[1]))
	return fallback


static func _colour(v: Variant) -> Color:
	if v is Array and (v as Array).size() >= 3:
		return Color(float(v[0]), float(v[1]), float(v[2]))
	return Color.WHITE


func _save(reason: StringName) -> void:
	if not _is_demo():
		SaveService.request_save(reason)


# --- Debug demo (screenshots) ------------------------------------------------------

## Debug-only arguments after [code]--[/code]:
## [code]--tavern-shot=<png path>[/code] save a 2x screenshot and quit;
## [code]--tavern-shot-at=<seconds>[/code] when (default 2.5);
## [code]--tavern-demo=<dialogue|forge|fortune|tales|background|pip|blessing>[/code] open that;
## [code]--tavern-runs=<n>[/code] [code]--tavern-hands=<n>[/code] [code]--tavern-embers=<n>[/code]
## seed the in-memory profile; [code]--tavern-x=<px>[/code] spawn x.
func _read_demo_args() -> void:
	if not OS.is_debug_build():
		return
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--tavern-"):
			continue
		var kv: PackedStringArray = a.trim_prefix("--tavern-").split("=", true, 1)
		_demo[kv[0]] = kv[1] if kv.size() > 1 else "1"


## True for screenshot demos (in-memory profile, no saves, no run start).
func _is_demo() -> bool:
	return not _demo.is_empty() and not (_demo.size() == 1 and _demo.has("autoplay"))


## [code]--tavern-autoplay[/code]: walks the whole pre-run flow on the real
## profile (background, first Tale, Fortune Roll, Pip) and opens the cellar
## door into RunFlow, then prints the new run. A smoke check; it saves.
func _autoplay() -> void:
	await get_tree().create_timer(0.3).timeout
	_cellar()
	var bg: Array[Dictionary] = unlocks.unlocked_backgrounds()
	director.choose_background(str(bg[0]["id"]) if not bg.is_empty() else "")
	if not director.offer().is_empty():
		director.choose_tale(str(director.offer()[0]))
	fortune.roll()
	if fortune.can_reroll():
		fortune.reroll()
	director.buy_pip_item()
	_refresh()
	print("autoplay: missing=", director.missing(fortune), " options=", director.run_options(fortune))
	_descend()


func _autoplay_report() -> void:
	var run: RunData = RunState.data
	print("autoplay: run status=", run.status, " tale=", run.tale_id, " bg=", run.background_id, " luck=", run.luck,
		" fortune=", run.fortune_value, "/", run.fortune_result_id, " gold=", run.gold, " hp=", run.hp, "/", run.max_hp,
		" consumables=", run.consumables, " stat_mods=", run.stat_mods, " run_flags=", run.run_flags.keys(),
		" runs_started=", flags.get_int("runs_started"))
	get_tree().quit()


func _demo_profile() -> ProfileData:
	var p := ProfileData.new()
	p.ember_cap = Profile.data.ember_cap
	p.embers = int(_demo.get("embers", "185"))
	var f := FlagStore.new(p, GameData.db)
	var runs: int = int(_demo.get("runs", "0"))
	if runs > 0:
		f.set_value("runs_started", runs)
		f.set_value("deaths_total", runs)
		f.set_value("deaths_by_enemy.cellar_grunt", 1)
		f.set_value("last_run.result", "death")
		f.set_value("last_run.killer", "cellar_grunt")
		f.set_value("last_run.act", 1)
		f.set_value("last_run.weapon", "shortsword")
		f.set_value("background", "brawler")
		f.set_value("last_run.tale", "missing_brewer")
	var hands: int = int(_demo.get("hands", "0"))
	if hands > 0:
		f.set_value("hands_won", hands)
		f.set_value("act_reached_max", 3)
		f.set_value("final_hand_won", hands >= GameData.db.balance_int("meta", "story.max_hands", 3))
	return p


func _run_demo() -> void:
	var what: String = str(_demo.get("demo", ""))
	match what:
		"dialogue":
			_player.position.x = _station_x("mara") - 34.0
			_talk("mara")
		"forge", "fortune", "tales", "background", "pip", "blessing":
			_player.position.x = _station_x({"forge": "brenna", "fortune": "ysolde", "tales": "tale_board", "background": "mara", "pip": "pip", "blessing": "ysolde"}[what]) - 30.0
			var panel: TavernPanel = _open_panel(what)
			if panel is FortunePanel:
				get_tree().create_timer(0.4).timeout.connect((panel as FortunePanel).throw_now)
	if _demo.has("lightning"):
		get_tree().create_timer(float(_demo.get("shot-at", "2.5")) - 0.15).timeout.connect(_ambience.flash_now)
	await get_tree().create_timer(float(_demo.get("shot-at", "2.5"))).timeout
	if what == "dialogue" and _view.is_typing():
		_view.complete_line()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path: String = str(_demo["shot"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("tavern shot saved: ", path)
	get_tree().quit()
