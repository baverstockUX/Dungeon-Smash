extends Control
## Composition root of the title screen (hud-and-menus.md rule 11). Reads
## Profile, RunState and GameData only.
##
## The tavern at night (assets/art/backgrounds/title/far.png) with pixel-art
## rain in three depths, splashes, eave drips, mist and rare distant
## lightning ([RainLayer]) and flickering window glow, the Last Orders logo in the empty sky with
## a candle glow behind it, and an oak menu: New night (to the tavern; refused
## in debug builds while data has errors), Continue the night (only with a
## saved run; shows where it stopped), Settings, Quit (hidden on the web).
## Keyboard, gamepad, mouse and touch all work; focus starts on Continue when
## there is a run, else New night.

const ART_PATH: String = "res://assets/art/backgrounds/title/far.png"
const SETTINGS_SCENE: String = "res://src/ui/menus/settings_screen.tscn"
## Lit windows and lamps in the title art (art pixels): x, y, radius.
const LIGHTS: Array[Vector3] = [
	Vector3(126, 159, 14), Vector3(230, 180, 12), Vector3(283, 178, 12), Vector3(355, 188, 12),
	Vector3(396, 187, 10), Vector3(136, 243, 20), Vector3(167, 240, 12), Vector3(270, 248, 20),
	Vector3(340, 248, 20), Vector3(195, 228, 10), Vector3(442, 274, 16),
]

@onready var _art: TextureRect = %Art
@onready var _glow_layer: Node2D = %Glows
@onready var _rain: RainLayer = %Rain
@onready var _logo: Label = %Logo
@onready var _logo_glow: Sprite2D = %LogoGlow
@onready var _menu_panel: PanelContainer = %MenuPanel
@onready var _new_night: Button = %NewNight
@onready var _continue: Button = %Continue
@onready var _continue_where: Label = %ContinueWhere
@onready var _settings: Button = %Settings
@onready var _quit: Button = %Quit
@onready var _data_errors: Label = %DataErrors
@onready var _overlay: CanvasLayer = %Overlay

var _ui: Dictionary = {}
var _glows: Array[Sprite2D] = []
var _t: float = 0.0


func _ready() -> void:
	UiShell.install(SceneRouter)
	# A run saved as ended but never concluded (closed during the results
	# screen) is banked now, exactly once (foundation-api.md 6.5).
	RunState.flow.credit_if_ended()
	_ui = GameData.db.balance("ui") if GameData.db != null else {}
	var title_cfg: Variant = _ui.get("title", {})
	var cfg: Dictionary = title_cfg if title_cfg is Dictionary else {}
	var settings: Dictionary = Profile.data.effective_settings() if Profile.data != null else {}
	_rain.configure(cfg, reduced_motion(settings), flashes_allowed(settings), Rng.streams.cosmetic() if Rng.streams != null else null)
	_rain.sky_art = _art
	_rain.lightning_struck.connect(_on_lightning)
	Bus.settings_changed.connect(_on_settings_changed)
	if ResourceLoader.exists(ART_PATH):
		_art.texture = load(ART_PATH)
	_build_glows()
	_new_night.pressed.connect(_on_new_night)
	_continue.pressed.connect(_on_continue)
	_settings.pressed.connect(_on_settings)
	_quit.pressed.connect(_on_quit)
	for b: Button in [_new_night, _continue, _settings, _quit]:
		b.focus_entered.connect(func() -> void: AudioDirector.play_sfx(&"ui_move"))
	_continue.visible = RunState.has_run()
	_continue_where.visible = _continue.visible
	if _continue.visible:
		_continue_where.text = UiFormat.act_row(RunState.data.act, RunState.data.row)
	_quit.visible = not OS.has_feature("web")
	var errors: int = GameData.error_count()
	_data_errors.visible = OS.is_debug_build() and errors > 0
	_data_errors.text = tr("Data errors: %d (F9)") % errors
	SceneRouter.input_service.mouse_motion_switches = true
	_apply_touch_sizes()
	Bus.input_scheme_changed.connect(func(_s: StringName) -> void: _apply_touch_sizes())
	UiFocus.chain([_continue, _new_night, _settings, _quit])
	(_continue if _continue.visible else _new_night).grab_focus()
	_intro()
	AudioDirector.play_music(&"music_title")


func _process(delta: float) -> void:
	_t += delta
	var cfg: Variant = _ui.get("title", {})
	var hz: float = float((cfg as Dictionary).get("glow_flicker_hz", 0.7)) if cfg is Dictionary else 0.7
	for i: int in _glows.size():
		var phase: float = i * 1.7
		var flicker: float = 0.5 * sin(_t * TAU * hz + phase) + 0.25 * sin(_t * TAU * hz * 2.3 + phase * 0.5)
		_glows[i].modulate.a = clampf(0.55 + 0.18 * flicker, 0.0, 1.0)
	var logo_hz: float = float((cfg as Dictionary).get("logo_glow_hz", 0.45)) if cfg is Dictionary else 0.45
	_logo_glow.modulate.a = 0.55 + 0.15 * sin(_t * TAU * logo_hz) + 0.05 * sin(_t * TAU * logo_hz * 3.1)


func _build_glows() -> void:
	var tex: GradientTexture2D = glow_texture(64)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for l: Vector3 in LIGHTS:
		var s := Sprite2D.new()
		s.texture = tex
		s.material = add
		s.position = Vector2(l.x, l.y)
		s.scale = Vector2.ONE * (l.z * 2.0 / 64.0)
		s.modulate = Color(UiPalette.HEARTH_4, 0.6)
		# Soft light, not pixel art: filter it so the falloff is smooth at
		# full resolution instead of 64 blocky steps.
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_glow_layer.add_child(s)
		_glows.append(s)
	_logo_glow.texture = glow_texture(256)
	_logo_glow.scale = Vector2(1.5, 0.5)
	_logo_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_logo_glow.material = add


## Reduced motion: the Reduce motion setting, or the system's
## reduce-animation preference.
static func reduced_motion(settings: Dictionary) -> bool:
	return AccessibilityApplier.motion_reduced(settings)


## Reduce motion or Reduce flashing toggled in Settings: the rain follows
## at once, behind the open settings screen.
func _on_settings_changed(key: StringName) -> void:
	if key != &"reduce_motion" and key != &"reduce_flashing":
		return
	var settings: Dictionary = Profile.data.effective_settings() if Profile.data != null else {}
	# Each setter rebuilds the rain, so only a real change is passed on.
	if _rain.reduced_motion != reduced_motion(settings):
		_rain.reduced_motion = reduced_motion(settings)
	if _rain.allow_flashes != flashes_allowed(settings):
		_rain.allow_flashes = flashes_allowed(settings)


## Lightning may flicker unless Reduce flashing (or a photosensitivity
## setting) is on.
static func flashes_allowed(settings: Dictionary) -> bool:
	return not (AccessibilityApplier.reduce_flashing(settings) or bool(settings.get("photosensitivity", false)))


## Distant thunder a moment after the flicker, as far-off storms sound.
func _on_lightning() -> void:
	var delay_s: float = Rng.streams.cosmetic().randf_range(1.2, 2.6) if Rng.streams != null else 1.8
	get_tree().create_timer(delay_s).timeout.connect(func() -> void: AudioDirector.play_sfx(&"thunder"))


## A soft round light texture (runtime lights may be soft: art bible 4.6 rule 5).
static func glow_texture(size: int) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0.9))
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.35, Color(1, 1, 1, 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = size
	t.height = size
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t


func _intro() -> void:
	# Shrink the oak panel to its buttons and pin it to the bottom right.
	_menu_panel.reset_size()
	var vp: Vector2 = get_viewport_rect().size
	_menu_panel.position = (vp - _menu_panel.get_combined_minimum_size() - Vector2(14, 14)).floor()
	_logo.modulate.a = 0.0
	_menu_panel.modulate.a = 0.0
	var x: float = _menu_panel.position.x
	_menu_panel.position.x = x + 24
	var t: Tween = create_tween()
	t.tween_property(_logo, "modulate:a", 1.0, 0.6).set_delay(0.1)
	t.parallel().tween_property(_menu_panel, "modulate:a", 1.0, 0.3).set_delay(0.35)
	t.parallel().tween_property(_menu_panel, "position:x", x, 0.3).set_delay(0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _apply_touch_sizes() -> void:
	var h: int = 20
	if SceneRouter.input_service.scheme == InputService.SCHEME_TOUCH:
		h = maxi(20, UiFormat.touch_target(float(get_window().size.y) / 360.0, float(_ui.get("touch_min_target_css", 44))))
	for b: Button in [_new_night, _continue, _settings, _quit]:
		b.custom_minimum_size.y = h


func _on_new_night() -> void:
	if OS.is_debug_build() and GameData.error_count() > 0:
		Bus.toast_requested.emit(tr("Fix the data errors before starting a night (F9 shows them)."))
		return
	AudioDirector.play_sfx(&"ui_confirm")
	SceneRouter.go(&"tavern")


func _on_continue() -> void:
	AudioDirector.play_sfx(&"ui_confirm")
	SceneRouter.go(&"run_map")


func _on_settings() -> void:
	var packed: PackedScene = load(SETTINGS_SCENE)
	var screen: Control = packed.instantiate()
	_overlay.add_child(screen)
	_menu_panel.visible = false
	screen.connect(&"closed", func() -> void:
		_menu_panel.visible = true
		_settings.grab_focus())


func _on_quit() -> void:
	get_tree().quit()
