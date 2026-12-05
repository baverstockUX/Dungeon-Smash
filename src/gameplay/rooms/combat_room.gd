extends Node2D
## Composition root of the combat room, scene ids [code]combat_room[/code] and
## [code]boss_room[/code] (architecture sections 6.1 and 7; rooms-and-floors.md).
## The only rooms code that reads autoloads: it takes the room id and kind
## from [code]RunState.data.node_state[/code], builds the room, places the
## player, runs the waves, and reports to [code]RunState.flow[/code]:
## [method RunFlow.on_enemy_killed] per kill, [method RunFlow.complete_node]
## with [code]{"cleared": true}[/code] when the player walks out, and
## [method RunFlow.player_died] on death.
##
## node_state keys read: room_id, kind ("fight", "elite", "boss"), act, row,
## flipped, boss_id (Tale boss swap), extra_wave_enemy_id (A Debt Called In),
## first_room (scripted first fight). Missing keys fall back to RunData and,
## for the room id, to [RoomPicker].
##
## Debug builds accept user args after [code]--[/code]: --room=<id>, --act=N,
## --kind=fight|elite|boss, --row=N, --seed=N, --tale=<id>,
## --room-shot=<png path> --room-seconds=N (screenshot, then quit; named apart
## from the UI module's --shot so the two never race), --room-autoclear (smoke
## test: every enemy dies shortly after spawning and the player is walked to
## the open exit; prints each step).

const PLAYER_SCENE: String = "res://src/gameplay/player/player.tscn"
const HUD_SCENE: String = "res://src/ui/hud/hud.tscn"
const FACTORY_SCRIPT: String = "res://src/gameplay/enemies/enemy_factory.gd"
const TOUCH_SCENE: String = "res://src/input/touch_controls.tscn"
const STAND_IN_PLAYER: GDScript = preload("res://src/gameplay/rooms/stand_ins/stand_in_player.gd")
const STAND_IN_ENEMY: GDScript = preload("res://src/gameplay/rooms/stand_ins/stand_in_enemy.gd")
## Pixels of view above row 0 (the 360 px view over a 352 px room).
const TOP_BAND_PX: int = 8
const RAMPS: Array[String] = ["M", "T", "V"]

var room_id: String = ""
var kind: String = "fight"
var act: int = 1
var layout: RoomLayout
var director: WaveDirector

var _db: GameDb
var _run: RunData
var _streams: RngStreams
var _room: Dictionary = {}
var _args: Dictionary = {}
var _built: Dictionary = {}
var _world: Node2D
var _actors: Node2D
var _player: Node2D
var _player_health: Health
var _camera: RoomCamera
var _overlay: RoomOverlay
var _hud: Node
var _factory: GDScript
var _selector: SpawnSelector
var _hazard_centres: Array[Vector2] = []
var _alive: Array[Node2D] = []
var _finished: bool = false


func _ready() -> void:
	_db = GameData.db
	_run = RunState.data
	_streams = Rng.streams
	_args = _debug_args()
	if not _streams.is_running():
		_streams.begin_run(int(_args.get("seed", _run.run_seed if _run.run_seed != 0 else 1)))
	_resolve_room()
	var t0: int = Time.get_ticks_usec()
	_build_scene()
	if _args.has("autoclear"):
		print("CombatRoom: built %s in %.1f ms" % [room_id, (Time.get_ticks_usec() - t0) / 1000.0])
	if layout == null:
		return
	_spawn_player()
	_setup_camera()
	_setup_hud()
	_setup_waves()
	_start_debug_capture()


## Picks the room: node_state first, then debug args, then the picker.
func _resolve_room() -> void:
	var ns: Dictionary = _run.node_state
	act = int(_args.get("act", ns.get("act", _run.act)))
	kind = str(_args.get("kind", ns.get("kind", "")))
	if kind == "":
		kind = "boss" if SceneRouter.current_id() == &"boss_room" else "fight"
	room_id = str(_args.get("room", ns.get("room_id", "")))
	if room_id != "" and _db.has_entry(&"rooms", room_id):
		_room = _db.room(room_id)
		if not _args.has("act") and not ns.has("act"):
			act = int(_room.get("act", act))
		kind = str(_room.get("kind", kind))
		return
	var picker := RoomPicker.new(_db, _streams)
	room_id = picker.pick(act, kind, _row(), _run.visited, _tale_id())
	_room = _db.room(room_id) if room_id != "" else {}


func _row() -> int:
	return maxi(1, int(_args.get("row", _run.node_state.get("row", _run.row))))


func _tale_id() -> String:
	return str(_args.get("tale", _run.tale_id))


func _build_scene() -> void:
	var tuning: Dictionary = _db.balance("rooms")
	var ramp_id: String = RAMPS[clampi(act, 1, 3) - 1]
	var ambience: Dictionary = tuning.get("ambience", {}).get(str(act), {})
	var canvas := CanvasLayer.new()
	canvas.layer = 10
	add_child(canvas)
	_overlay = RoomOverlay.new()
	canvas.add_child(_overlay)
	if _room.is_empty():
		push_error("CombatRoom: no room for act %d kind %s" % [act, kind])
		_overlay.status("No room data for act %d" % act, 2.0)
		get_tree().create_timer(2.0).timeout.connect(func() -> void: RunState.flow.complete_node({"cleared": true}))
		return
	layout = RoomParser.parse(_room, bool(_run.node_state.get("flipped", false)))
	if not layout.errors.is_empty():
		push_error("CombatRoom: %s: %s" % [room_id, ", ".join(layout.errors)])
	var backdrop := RoomBackdrop.new()
	backdrop.name = "Backdrop"
	add_child(backdrop)
	backdrop.setup(str(_room.get("backdrop", "act%d" % act)), ramp_id, tuning.get("parallax", {}), ambience,
		layout.bounds_px(), kind == "boss", float(tuning.get("ambience", {}).get("boss_modulate_scale", 1.0)))
	_world = Node2D.new()
	_world.name = "World"
	add_child(_world)
	var tiles := RoomTileset.new(str(_room.get("tileset", "act%d" % act)), ambience.get("fallback_ramp", ramp_id))
	var ctx := HazardContext.new()
	ctx.d20 = D20.new(_streams)
	ctx.stat_lookup = func(stat_name: StringName) -> int: return RunState.flow.stat(stat_name)
	ctx.on_roll = func(r: RollResult) -> void: Bus.roll_presented.emit(r)
	ctx.on_hit_stop = func(s: float) -> void: Bus.hit_stop_requested.emit(s)
	ctx.on_shake = func(a: float, d: float) -> void: Bus.camera_shake_requested.emit(a, d)
	ctx.on_sfx = func(cue: StringName) -> void: AudioDirector.play_sfx(cue)
	ctx.cosmetic = _streams.cosmetic()
	var builder := RoomBuilder.new(tiles, tuning.get("hazards", {}), act, kind == "elite", ctx)
	builder.light_params = tuning.get("lights", {})
	builder.water_speed_mult = float(tuning.get("water_speed_mult", 1.0))
	builder.spike_phase_step = float(tuning.get("hazards", {}).get("spikes", {}).get("phase_step_s", 0.0))
	var hook: Dictionary = tuning.get("tale_hooks", {}).get(_tale_id(), {})
	if str(hook.get("theme", "")) == "ember" and (hook.get("theme_acts", []) as Array).has(act) and kind == "fight":
		builder.hazard_swaps = {"mould": "ember"}
	_built = builder.build(layout, _world)
	_hazard_centres = layout.hazard_centres_px()
	_actors = Node2D.new()
	_actors.name = "Actors"
	_actors.z_index = 3
	_world.add_child(_actors)
	AudioDirector.play_music(StringName("music_boss_act%d" % act if kind == "boss" else "music_act%d" % act))


func _spawn_player() -> void:
	if ResourceLoader.exists(PLAYER_SCENE):
		var scene: PackedScene = load(PLAYER_SCENE) as PackedScene
		_player = scene.instantiate() as Node2D if scene != null else null
	if _player == null:
		_player = STAND_IN_PLAYER.new()
	_player.name = "Player"
	_player.add_to_group(&"player")
	if _player.has_method(&"setup"):
		_player.call(&"setup", _run, _db, _streams, RunState.flow.combat_mods())
	_player.position = layout.feet_px(layout.player_spawn)
	_actors.add_child(_player)
	var h: Variant = _player.get(&"health")
	_player_health = h as Health
	if _player.has_signal(&"died"):
		Signal(_player, &"died").connect(_on_player_died)
	var entry: RoomDoor = _built.get("entry")
	if entry != null:
		get_tree().create_timer(_db.balance_float("rooms", "entry_bar_delay_s", 0.5)).timeout.connect(func() -> void:
			entry.set_open(false, true, 0.25)
			AudioDirector.play_sfx(&"door_slam")
			Bus.camera_shake_requested.emit(2.0, 0.15))
	var exit: RoomDoor = _built.get("exit")
	if exit != null:
		exit.set_open(false, false)
		exit.player_exited.connect(_on_player_exited)


func _setup_camera() -> void:
	_camera = RoomCamera.new()
	_camera.name = "Camera"
	add_child(_camera)
	_camera.configure(_db.balance("rooms").get("camera", {}), layout.bounds_px(), TOP_BAND_PX)
	_camera.target = _player
	_camera.shake_scale = _shake_scale()
	_camera.make_current()
	_camera.snap_to_target()
	_overlay.bind_camera(_camera)
	Bus.camera_shake_requested.connect(_camera.shake)
	Bus.settings_changed.connect(func(key: StringName) -> void:
		if key == &"screen_shake_pct":
			_camera.shake_scale = _shake_scale())


func _shake_scale() -> float:
	return clampf(float(Profile.data.get_setting("screen_shake_pct", 100)) / 100.0, 0.0, 2.0)


func _setup_hud() -> void:
	if ResourceLoader.exists(HUD_SCENE):
		var scene: PackedScene = load(HUD_SCENE) as PackedScene
		if scene != null:
			_hud = scene.instantiate()
			add_child(_hud)
			if _hud.has_method(&"bind_player"):
				_hud.call(&"bind_player", _player)
	if ResourceLoader.exists(TOUCH_SCENE):
		var touch_scene: PackedScene = load(TOUCH_SCENE) as PackedScene
		if touch_scene != null:
			var touch: Node = touch_scene.instantiate()
			add_child(touch)
			var controls: Node = touch.get_node_or_null(^"TouchControls")
			if controls != null and controls.has_method(&"setup"):
				controls.call(&"setup", _db.controls().get("touch", {}), Profile.data.effective_settings())


func _setup_waves() -> void:
	if ResourceLoader.exists(FACTORY_SCRIPT):
		_factory = load(FACTORY_SCRIPT) as GDScript
	var t: Dictionary = _db.balance("rooms")
	_selector = SpawnSelector.new(_streams, &"rooms", float(t.get("spawn_min_distance_px", 192)),
		float(t.get("spawn_hazard_clearance_px", 96)), float(t.get("spawn_edge_pref_px", 160)))
	var ns: Dictionary = _run.node_state
	var ctx: Dictionary = {
		"act": act, "row": _row(), "tale_id": _tale_id(),
		"boss_id": str(ns.get("boss_id", "")),
		"extra_wave_enemy_id": str(ns.get("extra_wave_enemy_id", "")),
		"first_room": bool(ns.get("first_room", act == 1 and _row() == 1 and int(Profile.data.get_flag("runs_started", 0)) == 1 and not _args.has("room"))),
	}
	var waves: Array[Dictionary] = WavePlanner.new(_db, _streams).plan(_room, ctx)
	var size: String = RoomValidator.size_class(kind, layout.width, t.get("size_widths", {}))
	director = WaveDirector.new(waves, {
		"entry_s": float(t.get("entry_delay_s", 1.0)),
		"wave_pause_s": float(t.get("wave_pause_s", 1.6)),
		"spawn_stagger_s": float(t.get("spawn_stagger_s", 0.0)),
		"straggler_s": float(t.get("straggler_arrow_s", 10.0)),
		"alive_cap": int(t.get("alive_cap", {}).get(size, 8)),
	})
	director.spawn_requested.connect(_on_spawn_requested)
	director.wave_started.connect(_on_wave_started)
	director.straggler_flagged.connect(_on_straggler)
	director.room_cleared.connect(_on_room_cleared)
	director.start()


func _physics_process(delta: float) -> void:
	if director != null:
		director.tick(delta)


func _on_wave_started(index: int, total: int) -> void:
	if _args.has("autoclear"):
		print("CombatRoom: wave %d / %d" % [index + 1, total])
	if total > 1 or kind != "boss":
		_overlay.banner("Wave %d / %d" % [index + 1, total], _db.balance_float("rooms", "wave_banner_s", 2.0))
	AudioDirector.play_sfx(&"wave_start")


func _on_spawn_requested(enemy_id: String, spawn_point: String, bodies: int) -> void:
	var view := Rect2(_camera.get_screen_center_position() - get_viewport_rect().size * 0.5, get_viewport_rect().size)
	var marker: Dictionary = _selector.choose(_built.get("markers", [] as Array[Dictionary]), spawn_point, _player.global_position, _hazard_centres, view)
	var pos: Vector2 = marker.get("pos", layout.feet_px(layout.player_spawn) + Vector2(256, 0))
	var body: Node2D = _make_enemy(enemy_id)
	if body == null:
		director.adjust_alive(1 - bodies)
		director.on_enemy_died()
		return
	body.set_meta(&"room_bodies", bodies)
	body.position = pos
	_actors.add_child(body)
	if body.has_method(&"set_target"):
		body.call(&"set_target", _player)
	_alive.append(body)
	if body.has_signal(&"killed"):
		Signal(body, &"killed").connect(_on_enemy_killed.bind(body), CONNECT_ONE_SHOT)
	if not view.has_point(pos):
		_overlay.track(body, 1.2, RoomPalette.EMBER_RED)
	if _args.has("autoclear"):
		print("CombatRoom: spawned %s at %s" % [enemy_id, pos])
		get_tree().create_timer(0.6).timeout.connect(func() -> void:
			var h: Health = body.get(&"health") as Health if is_instance_valid(body) else null
			if h != null and h.hp > 0:
				h.apply(h.hp))
	if bool(body.get(&"is_boss")):
		var boss_health: Health = body.get(&"health") as Health
		if _hud != null and _hud.has_method(&"show_boss"):
			_hud.call(&"show_boss", body)
		elif boss_health != null:
			_overlay.show_boss(str(body.get(&"display_name")), boss_health)


## EnemyFactory when it exists (P2's contract), else the stand-in.
func _make_enemy(enemy_id: String) -> Node2D:
	var body: Node2D = null
	if _factory != null:
		body = _factory.call(&"create", enemy_id, act, _db, _streams) as Node2D
	if body == null:
		var stand_in: Node2D = STAND_IN_ENEMY.new()
		var tier: String = str(_db.enemy(enemy_id).get("tier", "boss" if kind == "boss" else "normal"))
		stand_in.call(&"configure", enemy_id, act, _db, tier == "boss")
		body = stand_in
	return body


func _on_enemy_killed(_signal_body: Node, body: Node2D) -> void:
	_alive.erase(body)
	_overlay.untrack(body)
	var xp: int = int(body.get(&"xp_value"))
	var gold: int = int(body.get(&"gold_value"))
	RunState.flow.on_enemy_killed(str(body.get(&"enemy_id")), xp, gold)
	_coin_burst(body.global_position + Vector2(0, -16), gold)
	if bool(body.get(&"is_boss")):
		if _hud != null and _hud.has_method(&"hide_boss"):
			_hud.call(&"hide_boss")
		_overlay.hide_boss()
	for i: int in int(body.get_meta(&"room_bodies", 1)):
		director.on_enemy_died()


func _on_straggler() -> void:
	for body: Node2D in _alive:
		if is_instance_valid(body):
			_overlay.track(body, -1.0, RoomPalette.GOLD)


## CLEARED: the release beat (rooms-and-floors.md Game Feel): hit-stop on the
## last kill, the exit bars lift with a chime, an arrow points the way.
func _on_room_cleared() -> void:
	if _args.has("autoclear"):
		print("CombatRoom: cleared")
		get_tree().create_timer(2.0).timeout.connect(func() -> void:
			var exit_door: RoomDoor = _built.get("exit")
			if exit_door != null:
				_player.global_position = exit_door.centre() + Vector2(0, 30))
	var clear: Dictionary = _db.balance_value("rooms", "clear", {})
	Bus.hit_stop_requested.emit(float(clear.get("hit_stop_s", 0.2)))
	var adjust: Dictionary = RunState.flow.notify(&"on_room_cleared", {"kind": kind, "act": act, "room_id": room_id})
	if _player_health != null and int(adjust.get("heal", 0)) > 0:
		_player_health.heal(int(adjust["heal"]))
	var exit: RoomDoor = _built.get("exit")
	get_tree().create_timer(float(clear.get("exit_arrow_delay_s", 0.8))).timeout.connect(func() -> void:
		AudioDirector.play_sfx(&"door_open_chime")
		_overlay.status("The way is open", 1.6)
		if exit != null:
			exit.set_open(true, true, float(clear.get("door_lift_s", 0.6)))
			var marker := Node2D.new()
			marker.position = exit.centre()
			_world.add_child(marker)
			_overlay.track(marker, -1.0, RoomPalette.SPARK)
		elif not _finished:
			_finish({"cleared": true}))


func _on_player_exited() -> void:
	_finish({"cleared": true})


func _finish(result: Dictionary) -> void:
	if _finished:
		return
	_finished = true
	result["room_id"] = room_id
	result["kind"] = kind
	if _args.has("autoclear"):
		print("CombatRoom: complete_node %s" % str(result))
		get_tree().quit()
	RunState.flow.complete_node(result)


func _on_player_died() -> void:
	if _finished:
		return
	_finished = true
	director.player_died()
	RunState.flow.player_died()


## Coins arc out of a kill and fly to the player (cosmetic; the gold itself
## is granted by RunFlow.on_enemy_killed).
func _coin_burst(from: Vector2, gold: int) -> void:
	var rng: RandomNumberGenerator = _streams.cosmetic()
	var fly_s: float = _db.balance_float("rooms", "clear.coin_fly_s", 0.55)
	for i: int in mini(gold, 8):
		var coin := Polygon2D.new()
		coin.polygon = PackedVector2Array([Vector2(-2, -1), Vector2(-1, -2), Vector2(1, -2), Vector2(2, -1), Vector2(2, 1), Vector2(1, 2), Vector2(-1, 2), Vector2(-2, 1)])
		coin.color = RoomPalette.GOLD
		coin.position = from
		coin.z_index = 20
		_world.add_child(coin)
		var burst: Vector2 = from + Vector2(rng.randf_range(-28.0, 28.0), rng.randf_range(-34.0, -12.0))
		var t: Tween = coin.create_tween()
		t.tween_property(coin, "position", burst, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_method(_coin_follow.bind(coin, burst), 0.0, 1.0, fly_s).set_delay(0.05 * i)
		t.tween_callback(coin.queue_free)


func _coin_follow(k: float, coin: Polygon2D, start: Vector2) -> void:
	if is_instance_valid(_player) and is_instance_valid(coin):
		coin.position = start.lerp(_player.global_position + Vector2(0, -24), k * k)


func _debug_args() -> Dictionary:
	var out: Dictionary = {}
	if not OS.is_debug_build():
		return out
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--") or not arg.contains("="):
			continue
		var kv: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"room", "kind", "tale":
				out[kv[0]] = kv[1]
			"room-shot":
				out["shot"] = kv[1]
			"act", "row", "seed":
				out[kv[0]] = kv[1].to_int()
			"room-seconds":
				out["seconds"] = kv[1].to_float()
	if OS.get_cmdline_user_args().has("--room-autoclear"):
		out["autoclear"] = true
	return out


## Debug: saves a screenshot after --room-seconds and quits (QA evidence).
func _start_debug_capture() -> void:
	if not _args.has("shot"):
		return
	await get_tree().create_timer(float(_args.get("seconds", 2.0))).timeout
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	var path: String = str(_args["shot"])
	var err: Error = img.save_png(path)
	print("CombatRoom: screenshot %s -> %s" % [path, error_string(err)])
	get_tree().quit()
