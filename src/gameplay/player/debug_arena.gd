extends Node2D
## Player debug arena (debug only, not in the SceneCatalogue): a cellar floor,
## two one-way platforms and a training dummy, for feel checks and evidence
## screenshots of the player mid-combo with hit effects.
##
## Run: godot --path . res://src/gameplay/player/debug_arena.tscn -- [args]
##   --weapon=<id>     weapon from data/weapons.json (default: the starting weapon)
##   --spell=<id>      spell from data/spells.json (default firebolt)
##   --seed=<int>      run seed for the attack stream
##   --autoplay=<name> combo, heavy, crit, spells, moves (scripted input)
##   --force_crit      debug only: every non-1 swing crits (crit_min 2), for crit evidence
##   --fallback        draw the procedural Newcomer instead of the sprite art
##   --numbers         show damage numbers (off by default per hud-and-menus.md)
##   --shot=<path>     save a screenshot (2x, nearest) when --shot_hit or --shot_time is reached
##   --shot_hit=<n>    take the shot a few frames after the nth landed hit
##   --shot_time=<s>   take the shot at s seconds
##   --quit_after=<s>  quit after s seconds

const PLAYER_SCENE: PackedScene = preload("res://src/gameplay/player/player.tscn")
const FLOOR_Y: float = 300.0
const ROOM_W: float = 960.0
const TILE: int = 16
const TILES_PATH: String = "res://assets/art/tiles/act1/tiles.png"
const FAR_PATH: String = "res://assets/art/backgrounds/act1/far.png"
const MID_PATH: String = "res://assets/art/backgrounds/act1/mid.png"

var player: PlayerBody
var dummy: TrainingDummy
var camera: Camera2D
var shake: ShakeState
var streams: RngStreams
var args: Dictionary = {}
var script_frame := PlayerInputFrame.new()
var platforms: Array[Rect2] = [Rect2(160, 204, 96, 8), Rect2(620, 188, 112, 8)]
var _t: float = 0.0
var _hits: int = 0
var _shot_pending: int = -1
var _shot_taken: bool = false
var _tiles: Texture2D
var _cosmetic: RandomNumberGenerator


func _ready() -> void:
	_parse_args()
	if GameData.db == null or not GameData.db.is_loaded():
		Composition.register_effects(GameData.effects)
		GameData.load_all()
	var db: GameDb = GameData.db
	SceneRouter.input_service.apply_controls(db.controls())
	streams = RngStreams.new()
	streams.begin_run(int(args.get("seed", "20261205")))
	_cosmetic = streams.cosmetic()
	shake = ShakeState.new(db.balance_float("combat", "shake_cap", 8.0), db.balance_float("combat", "shake_half_life", 0.06))
	Bus.camera_shake_requested.connect(func(a: float, _d: float) -> void: shake.add(a))
	_tiles = load(TILES_PATH) if ResourceLoader.exists(TILES_PATH) else null
	_build_backdrop()
	_build_world()
	dummy = TrainingDummy.new()
	dummy.position = Vector2(520, FLOOR_Y)
	add_child(dummy)
	player = PLAYER_SCENE.instantiate()
	player.position = Vector2(462, FLOOR_Y)
	add_child(player)
	if args.has("fallback"):
		player.visual.build(PlayerAnimator.ENTITY_ID, true)
	var run := RunData.new()
	run.weapon_id = String(args.get("weapon", ""))
	run.spell_id = String(args.get("spell", "firebolt"))
	var mods: Dictionary = {"stat_might": 1, "stat_finesse": 1, "stat_wits": 1}
	if args.has("force_crit"):
		mods["crit_min"] = 2
	player.setup(run, db, streams, mods)
	player.show_damage_numbers = args.has("numbers") or player.show_damage_numbers
	player.hit_dealt.connect(_on_hit_dealt)
	player.died.connect(func() -> void: player.position = Vector2(430, FLOOR_Y))
	if args.has("autoplay"):
		player.scripted_input = script_frame
	camera = Camera2D.new()
	camera.position_smoothing_enabled = false
	add_child(camera)
	camera.make_current()
	_add_hint()


func _parse_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		if not a.begins_with("--"):
			continue
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "true"


func _build_backdrop() -> void:
	for path: String in [FAR_PATH, MID_PATH]:
		if not ResourceLoader.exists(path):
			continue
		var layer := Parallax2D.new()
		layer.scroll_scale = Vector2(0.3, 1.0) if path == FAR_PATH else Vector2(0.6, 1.0)
		layer.repeat_size = Vector2(640, 0)
		layer.repeat_times = 3
		layer.z_index = -20 if path == FAR_PATH else -15
		var spr := Sprite2D.new()
		spr.texture = load(path)
		spr.centered = false
		spr.position = Vector2(0, FLOOR_Y - 330)
		layer.add_child(spr)
		add_child(layer)


func _build_world() -> void:
	_solid(Rect2(-64, FLOOR_Y, ROOM_W + 128, 96))
	_solid(Rect2(-64, -200, 64, FLOOR_Y + 300))
	_solid(Rect2(ROOM_W, -200, 64, FLOOR_Y + 300))
	for r: Rect2 in platforms:
		var body := StaticBody2D.new()
		body.collision_layer = PhysicsLayers.WORLD_ONEWAY
		body.collision_mask = 0
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = r.size
		shape.shape = rect
		shape.position = r.get_center()
		shape.one_way_collision = true
		body.add_child(shape)
		add_child(body)


func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = PhysicsLayers.WORLD_SOLID
	body.collision_mask = 0
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = r.size
	shape.shape = rect
	shape.position = r.get_center()
	body.add_child(shape)
	add_child(body)


func _add_hint() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var hud := ArenaHud.new()
	hud.player = player
	layer.add_child(hud)


func _physics_process(delta: float) -> void:
	_t += delta
	if args.has("autoplay"):
		_autoplay(String(args["autoplay"]))
	var quit_after: float = float(args.get("quit_after", "0"))
	if quit_after > 0.0 and _t >= quit_after:
		get_tree().quit()


func _process(delta: float) -> void:
	var look: float = float(player.facing()) * 40.0
	var target: Vector2 = player.global_position + Vector2(look, -60)
	target.x = clampf(target.x, 320, ROOM_W - 320)
	target.y = minf(target.y, FLOOR_Y - 120)
	camera.position = camera.position.lerp(target, 1.0 - pow(0.001, delta)) if _t > 0.1 else target
	camera.offset = shake.offset(delta, _cosmetic)
	queue_redraw()
	_maybe_shot()


func _on_hit_dealt(_target: Hurtbox, _info: HitInfo) -> void:
	_hits += 1
	if args.has("shot_hit") and _hits == int(args["shot_hit"]) and not _shot_taken:
		_shot_pending = 3


func _maybe_shot() -> void:
	if not args.has("shot") or _shot_taken:
		return
	if args.has("shot_time") and _t >= float(args["shot_time"]):
		_shot_pending = 0
	if _shot_pending < 0:
		return
	if _shot_pending > 0:
		_shot_pending -= 1
		return
	_shot_taken = true
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.resize(img.get_width() * 2, img.get_height() * 2, Image.INTERPOLATE_NEAREST)
	var path: String = String(args["shot"])
	var err: Error = img.save_png(path)
	print("debug_arena: shot %s (%s) at %.2f s, hits %d" % [path, error_string(err), _t, _hits])


## Scripted input for evidence runs. Times in seconds.
func _autoplay(name: String) -> void:
	var f := script_frame
	f.move_x = 0.0
	match name:
		"combo", "crit":
			_press_at([0.30, 0.40, 0.48, 0.56, 0.64, 0.72, 0.80, 0.88], "attack")
			_press_at([1.60], "heavy")
		"heavy":
			_press_at([0.30], "heavy")
		"spells":
			_press_at([0.30], "cast")
		"moves":
			if _t < 0.6:
				f.move_x = -1.0
			_press_at([0.7], "jump")
			f.jump_held = _t > 0.7 and _t < 1.0
			_press_at([0.95], "dash")
			_press_at([1.5], "dash")


func _press_at(times: Array, action: String) -> void:
	for at: float in times:
		if _t >= at and _t - get_physics_process_delta_time() < at:
			match action:
				"attack":
					script_frame.attack_pressed = true
				"heavy":
					script_frame.heavy_pressed = true
				"cast":
					script_frame.cast_pressed = true
				"jump":
					script_frame.jump_pressed = true
				"dash":
					script_frame.dash_pressed = true


func _draw() -> void:
	var p := CombatPalette
	# Floor: tile surface row then interior fill, or palette blocks without art.
	var x: float = -64.0
	var i: int = 0
	while x < ROOM_W + 64.0:
		if _tiles != null:
			draw_texture_rect_region(_tiles, Rect2(x, FLOOR_Y, TILE, TILE), Rect2((i % 8) * TILE, 0, TILE, TILE))
			for row: int in range(1, 6):
				draw_texture_rect_region(_tiles, Rect2(x, FLOOR_Y + row * TILE, TILE, TILE), Rect2(((i + row * 3) % 8) * TILE, TILE, TILE, TILE))
		else:
			draw_rect(Rect2(x, FLOOR_Y, TILE, 96), p.UMBRA)
			draw_rect(Rect2(x, FLOOR_Y, TILE, 3), p.ASH)
		x += TILE
		i += 1
	for r: Rect2 in platforms:
		var n: int = int(r.size.x / TILE)
		for k: int in n:
			var col: int = 1
			if k == 0:
				col = 0
			elif k == n - 1:
				col = 2
			if _tiles != null:
				draw_texture_rect_region(_tiles, Rect2(r.position.x + k * TILE, r.position.y, TILE, TILE), Rect2(col * TILE, 2 * TILE, TILE, TILE))
			else:
				draw_rect(Rect2(r.position.x + k * TILE, r.position.y, TILE, 8), p.OAK)


## Minimal debug read-out: HP, mana, state, weapon and controls.
class ArenaHud:
	extends Control
	var player: PlayerBody

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if player == null or player.health == null:
			return
		var p := CombatPalette
		draw_rect(Rect2(8, 8, 104, 8), p.INK)
		draw_rect(Rect2(9, 9, 102.0 * player.health.hp / player.health.max_hp, 6), p.BLOOD)
		draw_rect(Rect2(8, 18, 104, 6), p.INK)
		draw_rect(Rect2(9, 19, 102.0 * player.mana / maxf(player.caster.max_mana, 1), 4), p.DAMP)
		PixelFont.draw(self, Vector2(118, 8), "%d/%d" % [player.health.hp, player.health.max_hp], p.CANDLE)
		PixelFont.draw(self, Vector2(8, 30), "%s  %s" % [player.runner.weapon_id, PlayerMotor.state_name(player.motor.state)], p.BONE)
		PixelFont.draw(self, Vector2(8, 340), "DEBUG ARENA  J ATK  K HVY  L DASH  I CAST", p.PEWTER)
