class_name EndingView
extends Node2D
## The ending scene (scene id [code]ending[/code]; dialogue-and-story.md,
## Endings): the tavern at dawn, the camera resting on each patron in turn
## while their vignette is told, then the "Last Orders" or "Full House"
## title card. Marks the save and continues to the run results.
##
## RunFlow routes every victory here. Only the Final Hand (a win on a run
## that started with the maximum Hands) plays the ending; any other win
## goes straight on to [code]run_results[/code].
##
## Accept skips to the next beat. Debug: [code]--ending-demo=base|full[/code]
## plays it on an in-memory profile; add [code]--ending-shot=<png>[/code]
## and [code]--ending-shot-at=<s>[/code] for a screenshot.

const P = preload("res://src/meta/tavern/tavern_palette.gd")
## The tavern art layers, as the tavern draws them (manifest-environments.md).
const NEAR_PATH: String = TavernView.NEAR_PATH
const FAR_PATH: String = TavernView.FAR_PATH
const MID_PATH: String = TavernView.MID_PATH
const TILES_PATH: String = TavernView.TILES_PATH
const TILE_W: float = 640.0
const FOCUS_X: Dictionary = {"mara": 250.0, "tobin": 336.0, "brenna": 500.0, "ysolde": 1010.0, "pip": 820.0, "front_door": 120.0}

var db: GameDb
var profile: ProfileData
var flags: FlagStore
var script_: EndingScript

var _demo: Dictionary = {}
var _camera: Camera2D
var _caption: Label
var _caption_panel: PanelContainer
var _title: Label
var _subtitle: Label
var _black: ColorRect
var _skip: bool = false
var _floor_y: float = 304.0


func _ready() -> void:
	_read_demo_args()
	db = GameData.db
	profile = ProfileData.new() if not _demo.is_empty() else Profile.data
	flags = FlagStore.new(profile, db)
	if _demo.is_empty() and not _record_final_hand():
		# Not the Final Hand (RunFlow only routes the Final Hand here; this is
		# the safety net): straight on to the results once the router has
		# finished fading this scene in, so the hand-off is never refused.
		_build_black()
		_black.color.a = 1.0
		_leave_when_ready()
		return
	if not _demo.is_empty():
		_seed_demo()
	script_ = EndingScript.new(db, flags)
	_floor_y = float(db.balance_value("meta", "tavern.floor_y", 304.0))
	_build_stage()
	_build_black()
	_play()


func _tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _leave_when_ready() -> void:
	while SceneRouter.is_transitioning():
		await get_tree().process_frame
	SceneRouter.go(&"run_results")


## Records the run (RunFlow already counted the Hand). Returns true when it
## was the Final Hand.
func _record_final_hand() -> bool:
	var run: RunData = RunState.data
	if run == null or run.run_id <= 0:
		return false
	var result: Dictionary = run.last_result
	var max_hands: int = db.balance_int("meta", "story.max_hands", 3)
	var final: bool = str(result.get("outcome", "")) == "victory" and int(run.run_flags.get("hands_won_at_start", 0)) >= max_hands
	var info: Dictionary = {"flow_recorded": true, "final_hand": final, "tale_completed": bool(result.get("tale_completed", false)),
		"tale_first": bool(result.get("first_tale_completion", false))}
	StoryRecorder.new(db, flags, profile, GameData.effects).record_run_end(run, str(result.get("outcome", "victory")), "", info)
	SaveService.request_save(&"ending")
	return final


func _build_stage() -> void:
	var road: Texture2D = _tex(FAR_PATH)
	if road != null:
		# The road outside, through the window glass, at its own slow scroll.
		var road_par := Parallax2D.new()
		road_par.scroll_scale = Vector2(float(db.balance_value("meta", "tavern.road_scroll", 0.15)), 1.0)
		road_par.repeat_size = Vector2(TILE_W, 0)
		road_par.repeat_times = 3
		road_par.z_index = -12
		var rs := Sprite2D.new()
		rs.texture = road
		rs.centered = false
		road_par.add_child(rs)
		add_child(road_par)
	var near: Texture2D = _tex(NEAR_PATH)
	for i: int in 2:
		if near != null:
			var s := Sprite2D.new()
			s.texture = near
			s.centered = false
			s.position = Vector2(TILE_W * float(i), 0)
			s.z_index = -10
			add_child(s)
	var planks := ColorRect.new()
	planks.color = P.W1
	planks.position = Vector2(0, TavernView.WALL_BOTTOM)
	planks.size = Vector2(TILE_W * 2.0, 360.0 - TavernView.WALL_BOTTOM)
	planks.z_index = -11
	add_child(planks)
	var atlas: Texture2D = _tex(TILES_PATH)
	if atlas != null and atlas.get_width() >= 128 and atlas.get_height() >= 48:
		var boards := TavernFloor.new()
		boards.atlas = atlas
		boards.floor_y = _floor_y
		boards.width = TILE_W * 2.0
		boards.decor = TavernView.FLOOR_DECOR
		boards.z_index = -9
		add_child(boards)
	var foreground: Texture2D = _tex(MID_PATH)
	if foreground != null:
		var fg := Parallax2D.new()
		fg.scroll_scale = Vector2(float(db.balance_value("meta", "tavern.foreground_scroll", 1.25)), 1.0)
		fg.repeat_size = Vector2(TILE_W, 0)
		fg.repeat_times = 3
		fg.z_index = 6
		var fs := Sprite2D.new()
		fs.texture = foreground
		fs.centered = false
		fg.add_child(fs)
		add_child(fg)
	var amb := TavernAmbience.new()
	amb.z_index = -4
	amb.dawn = true
	amb.rain_intensity = 0.0
	amb.lightning_s = Vector2.ZERO
	amb.clock_minutes = 64
	amb.clock_running = true
	amb.clock_centre = TavernView.CLOCK
	for i: int in 2:
		for w: Rect2 in TavernView.WINDOWS:
			amb.windows.append(Rect2(w.position + Vector2(TILE_W * float(i), 0), w.size))
	add_child(amb)
	var props := TavernProps.new()
	props.hands = 3
	props.z_index = -3
	add_child(props)
	var front := TavernProps.new()
	front.front = true
	front.z_index = 2
	add_child(front)
	var dawn := CanvasModulate.new()
	var c: Variant = db.balance_value("meta", "tavern.ambient_dawn", [0.95, 0.88, 0.78])
	dawn.color = Color(float(c[0]), float(c[1]), float(c[2])) if c is Array and (c as Array).size() >= 3 else Color.WHITE
	add_child(dawn)
	for id: String in ["mara", "tobin", "brenna", "pip"]:
		_figure(id, FOCUS_X[id] + (12.0 if id == "brenna" else 0.0))
	if flags.get_bool("brenna_brother_found"):
		_figure("hal", FOCUS_X["brenna"] - 34.0)
	_camera = Camera2D.new()
	_camera.limit_left = 0
	_camera.limit_right = int(TILE_W * 2.0)
	_camera.limit_top = 0
	_camera.limit_bottom = 360
	_camera.position = Vector2(FOCUS_X["mara"], 180)
	add_child(_camera)
	_camera.make_current()
	var ui := CanvasLayer.new()
	ui.layer = 20
	add_child(ui)
	_caption_panel = PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(P.N1, 0.8)
	st.border_color = P.W3
	st.set_border_width_all(1)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	_caption_panel.add_theme_stylebox_override("panel", st)
	_caption_panel.position = Vector2(80, 296)
	_caption_panel.custom_minimum_size = Vector2(480, 0)
	_caption_panel.modulate.a = 0.0
	ui.add_child(_caption_panel)
	_caption = Label.new()
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.custom_minimum_size = Vector2(460, 0)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", 12)
	_caption.add_theme_color_override("font_color", P.N8)
	_caption_panel.add_child(_caption)


func _figure(id: String, x: float) -> void:
	var p := PatronView.new()
	p.patron_id = id
	p.position = Vector2(x, _floor_y)
	p.bob_px = 1.0
	add_child(p)


func _build_black() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 30
	add_child(layer)
	_black = ColorRect.new()
	_black.color = Color(P.N1, 1.0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_black)
	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 32)
	_title.add_theme_color_override("font_color", P.H5)
	_title.modulate.a = 0.0
	layer.add_child(_title)
	_subtitle = Label.new()
	_subtitle.position = Vector2(80, 214)
	_subtitle.size = Vector2(480, 60)
	_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle.add_theme_font_size_override("font_size", 12)
	_subtitle.add_theme_color_override("font_color", P.W6)
	_subtitle.modulate.a = 0.0
	layer.add_child(_subtitle)


func _play() -> void:
	var fade: float = db.balance_float("meta", "ending.fade_s", 1.0)
	var hold: float = db.balance_float("meta", "ending.vignette_s", 6.0)
	if _demo.has("shot"):
		_shoot.call_deferred()
	await _tween(_black, "color:a", 0.0, fade)
	for beat: Dictionary in script_.beats():
		var focus: String = str(beat["focus"])
		if beat["id"] == "base_bell":
			AudioDirector.play_sfx(&"tavern_bell")
		if FOCUS_X.has(focus):
			await _tween(_camera, "position:x", clampf(float(FOCUS_X[focus]), 320.0, TILE_W * 2.0 - 320.0), fade)
		_caption.text = str(beat["text"])
		await _tween(_caption_panel, "modulate:a", 1.0, fade * 0.5)
		await _wait(hold)
		await _tween(_caption_panel, "modulate:a", 0.0, fade * 0.5)
	script_.mark_seen()
	if _demo.is_empty():
		SaveService.request_save(&"ending")
	_title.text = script_.title()
	_subtitle.text = script_.subtitle()
	await _tween(_black, "color:a", 1.0, fade)
	await _tween(_title, "modulate:a", 1.0, fade)
	await _tween(_subtitle, "modulate:a", 1.0, fade * 0.5)
	await _wait(db.balance_float("meta", "ending.title_s", 4.0))
	if _demo.is_empty():
		SceneRouter.go(&"run_results")


func _tween(obj: Object, prop: String, value: Variant, seconds: float) -> void:
	var tw := create_tween()
	tw.tween_property(obj, prop, value, seconds if not _skip else 0.01)
	await tw.finished


func _wait(seconds: float) -> void:
	var left: float = seconds
	_skip = false
	while left > 0.0 and not _skip:
		await get_tree().process_frame
		left -= get_process_delta_time()
	_skip = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"interact"):
		get_viewport().set_input_as_handled()
		_skip = true


func _read_demo_args() -> void:
	if not OS.is_debug_build():
		return
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--ending-"):
			var kv: PackedStringArray = a.trim_prefix("--ending-").split("=", true, 1)
			_demo[kv[0]] = kv[1] if kv.size() > 1 else "1"


func _seed_demo() -> void:
	flags.set_value("hands_won", db.balance_int("meta", "story.max_hands", 3))
	flags.set_value("final_hand_won", true)
	if str(_demo.get("demo", "base")) == "full":
		for f: Variant in db.balance_value("meta", "ending.full_house_flags", []):
			flags.set_value(str(f), true)


func _shoot() -> void:
	await get_tree().create_timer(float(_demo.get("shot-at", "3.0"))).timeout
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path: String = str(_demo["shot"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	img.save_png(path)
	print("ending shot saved: ", path)
	get_tree().quit()
