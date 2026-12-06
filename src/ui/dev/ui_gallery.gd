extends Node
## Debug gallery for UI evidence screenshots (production/qa/evidence/ui/).
## Not routed and not shipped: run it directly.
## [codeblock]
## godot --path . res://src/ui/dev/ui_gallery.tscn -- --screen=hud --gallery-shot=production/qa/evidence/ui/hud.png
## [/codeblock]
## Screens: title, title_run, hud, hud_low, hud_scaled, roll, roll_tumble, roll_offer, roll_adv,
## pause, abandon, settings, settings_display, settings_audio, settings_controls,
## rebind, rebind_swap, toasts, errors, fader. Options: --text=125|150,
## --hud-scale=125|150, --touch, --settle=<seconds> (wait before the shot),
## --pixel-perfect=auto|on|off (window stretch; "off" is what the browser
## build does on a phone), --on=<setting>[,<setting>] (switch toggles on
## first, e.g. reduce_motion), --focus=<setting> (focus that row on a
## settings tab, so it is scrolled into view and highlighted).

const DUMMY: Script = preload("res://src/ui/dev/dummy_body.gd")

var _args: Dictionary = {}
var _hud: Hud
var _player: CharacterBody2D


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_boot()
	if _args.has("pixel-perfect"):
		var pp: String = str(_args["pixel-perfect"])
		var v: Variant = true if pp == "on" else (false if pp == "off" else "auto")
		get_window().content_scale_stretch = AccessibilityApplier.content_stretch(v, AccessibilityApplier.project_stretch_mode())
	# Never hang a capture run.
	get_tree().create_timer(20.0, true, false, true).timeout.connect(get_tree().quit)
	UiShell.install(SceneRouter)
	# The gallery times its own capture (--gallery-shot=), after the screen settles.
	var shot: UiShot = null
	if _args.has("gallery-shot"):
		shot = UiShot.new()
		shot.path = ""
		add_child(shot)
	if _args.has("touch"):
		SceneRouter.input_service.scheme = InputService.SCHEME_TOUCH
	await get_tree().process_frame
	await _show(str(_args.get("screen", "hud")))
	if shot != null:
		await get_tree().create_timer(float(_args.get("settle", "0.25")), true, false, true).timeout
		await RenderingServer.frame_post_draw
		shot.save_now(str(_args["gallery-shot"]))
		get_tree().quit()


func _boot() -> void:
	Composition.register_effects(GameData.effects)
	GameData.load_all()
	var db: GameDb = GameData.db
	var defaults: Variant = db.balance_value("settings", "defaults", {})
	Profile.data.setting_defaults = defaults if defaults is Dictionary else {}
	SceneRouter.input_service.apply_controls(db.controls())
	if _args.has("text"):
		Profile.data.set_setting("text_scale_pct", int(_args["text"]))
	if _args.has("hud-scale"):
		Profile.data.set_setting("ui_scale_pct", int(_args["hud-scale"]))
	if _args.has("on"):
		for key: String in str(_args["on"]).split(",", false):
			Profile.data.set_setting(key, true)
	AccessibilityApplier.new(preload("res://assets/ui/theme.tres")).apply(Profile.data.effective_settings())
	var run := RunData.new()
	run.run_id = 7
	run.status = RunData.STATUS_ACTIVE
	run.act = 1
	run.row = 4
	run.level = 3
	run.xp = 61
	run.gold = 87
	run.embers_pending = 12
	run.luck = 2
	run.hp = 84
	run.max_hp = 110
	run.relics = [{"id": "lucky_coin", "state": {}}, {"id": "brass_knuckles", "state": {}},
		{"id": "pip_s_ledger", "state": {}}, {"id": "old_hand", "state": {}}, {"id": "candle_stub", "state": {}}]
	RunState.begin(run)


func _show(screen: String) -> void:
	match screen:
		"title", "title_run":
			if screen == "title":
				RunState.clear()
			add_child(preload("res://src/ui/title/title_screen.tscn").instantiate())
		"hud", "hud_low", "hud_scaled", "toasts":
			_scene_backdrop()
			await _hud_screen(screen)
		"roll", "roll_tumble", "roll_offer", "roll_adv":
			_scene_backdrop()
			await _hud_screen("hud_plain")
			await _roll_screen(screen)
		"pause", "abandon":
			_scene_backdrop()
			await _hud_screen("hud_plain")
			var pause: PauseMenu = preload("res://src/ui/menus/pause_menu.tscn").instantiate()
			add_child(pause)
			await get_tree().process_frame
			pause.open()
			if screen == "abandon":
				await get_tree().create_timer(0.3, true, false, true).timeout
				pause.call(&"_on_abandon")
		"settings", "settings_display", "settings_audio", "settings_controls":
			_title_backdrop()
			var layer := CanvasLayer.new()
			layer.layer = 20
			add_child(layer)
			var s: SettingsScreen = preload("res://src/ui/menus/settings_screen.tscn").instantiate()
			layer.add_child(s)
			await get_tree().process_frame
			var tab: int = ["settings", "settings_display", "settings_audio", "settings_controls"].find(screen)
			if tab > 0:
				s.call(&"_show_tab", tab)
			if _args.has("focus"):
				var row: Variant = (s.get(&"_rows") as Dictionary).get(str(_args["focus"]))
				if row is Control:
					await get_tree().process_frame
					(row as Control).grab_focus()
		"rebind", "rebind_swap":
			_title_backdrop()
			var layer := CanvasLayer.new()
			layer.layer = 20
			add_child(layer)
			var r: RebindScreen = preload("res://src/ui/menus/rebind_screen.tscn").instantiate()
			layer.add_child(r)
			if screen == "rebind_swap":
				await get_tree().process_frame
				r.call(&"_begin_capture", "jump", RebindModel.KEYBOARD, 0, null)
				r.call(&"_try_assign", "K")
		"errors":
			_title_backdrop()
			var o: DataErrorOverlay = preload("res://src/ui/common/data_error_overlay.tscn").instantiate()
			add_child(o)
			o.show_errors(PackedStringArray([
				'DATA ERROR [rooms.json] rooms[7] id=cellar_03 waves[1].spawns[0]: enemy_id "cellar_grunnt" not found in enemies.json',
				'DATA ERROR [relics.json] relics[2] id=lucky_coin effects[0]: unknown effect type "luck_add"',
				'DATA WARNING [events.json] events[4] id=dice_game: unknown field "odds"',
			]), 2, 50)
		"fader":
			_title_backdrop()
			var black := ColorRect.new()
			black.color = Color(0, 0, 0, 1)
			black.set_anchors_preset(Control.PRESET_FULL_RECT)
			var l := CanvasLayer.new()
			l.layer = 100
			add_child(l)
			l.add_child(black)
			var f: Node = SceneRouter.get_node(NodePath(UiShell.FADER_NAME))
			f.call(&"_begin")


func _scene_backdrop() -> void:
	var bg := CanvasLayer.new()
	bg.layer = -10
	add_child(bg)
	for part: String in ["far", "mid"]:
		var path: String = "res://assets/art/backgrounds/act1/%s.png" % part
		if ResourceLoader.exists(path):
			var t := TextureRect.new()
			t.texture = load(path)
			t.set_anchors_preset(Control.PRESET_FULL_RECT)
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg.add_child(t)
	var floor_rect := ColorRect.new()
	floor_rect.color = UiPalette.UMBRA
	floor_rect.position = Vector2(0, 300)
	floor_rect.size = Vector2(640, 60)
	bg.add_child(floor_rect)
	_player = DUMMY.new()
	_player.position = Vector2(240, 300)
	add_child(_player)


func _title_backdrop() -> void:
	var bg := CanvasLayer.new()
	bg.layer = -10
	add_child(bg)
	var t := TextureRect.new()
	t.texture = load("res://assets/art/backgrounds/title/far.png")
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.add_child(t)


func _hud_screen(screen: String) -> void:
	_hud = preload("res://src/ui/hud/hud.tscn").instantiate()
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.set_wave(2, 3)
	if screen == "hud_plain":
		return
	await get_tree().create_timer(0.2).timeout
	match screen:
		"hud":
			var boss: CharacterBody2D = DUMMY.new()
			boss.set(&"is_boss", true)
			boss.set(&"display_name", "The Cellar Warden")
			boss.set(&"phase_thresholds", [0.66, 0.33])
			boss.set(&"health", Health.new(400))
			boss.position = Vector2(470, 300)
			add_child(boss)
			_hud.show_boss(boss)
			(boss.get(&"health") as Health).apply(150)
			boss.emit_signal(&"phase_changed", 2)
			_damage(26)
			RunState.data.gold = 112
			RunState.data.luck = 3
			await get_tree().create_timer(0.5).timeout
			_crit()
		"hud_low":
			_damage(84)
			await get_tree().create_timer(0.6).timeout
			var f := RollResult.new()
			f.kind = &"attack"
			f.natural = 1
			f.is_fumble = true
			Bus.roll_presented.emit(f)
			var s := RollResult.new()
			s.kind = &"save"
			s.natural = 13
			s.stat = &"wits"
			s.modifier = 2
			s.modifier_parts = [{"label": "Wits", "value": 2}]
			s.dc = 12
			s.success = true
			_player.position.x = 420
			Bus.roll_presented.emit(s)
		"hud_scaled":
			_damage(30)
			await get_tree().create_timer(0.5).timeout
			_crit()
		"toasts":
			Bus.toast_requested.emit("Saved")
			Bus.toast_requested.emit("Luck full")
			Bus.toast_requested.emit("Your save was restored from a backup.")


func _damage(amount: int) -> void:
	(_player.get(&"health") as Health).apply(amount)
	_player.emit_signal(&"mana_changed", 18, 50)


func _crit() -> void:
	var r := RollResult.new()
	r.kind = &"attack"
	r.natural = 20
	r.is_crit = true
	Bus.roll_presented.emit(r)


func _roll_screen(screen: String) -> void:
	var panel: RollPanel = preload("res://src/ui/roll_panel/roll_panel.tscn").instantiate()
	add_child(panel)
	await get_tree().process_frame
	var r := RollResult.new()
	r.kind = &"check"
	r.stat = &"charm"
	r.natural = 14
	r.dice = [14]
	r.modifier_parts = [{"label": "Charm", "value": 2}, {"label": "Lucky Coin", "value": 1}]
	r.modifier = 3
	r.dc = 16
	r.success = true
	var reroll := Callable()
	if screen == "roll_offer":
		r.natural = 9
		r.dice = [9]
		r.stat = &"wits"
		r.modifier_parts = [{"label": "Wits", "value": 1}]
		r.modifier = 1
		r.success = false
		reroll = func() -> RollResult:
			var n := RollResult.new()
			n.kind = &"check"
			n.natural = 18
			n.dice = [18]
			n.modifier = 1
			n.dc = 16
			n.success = true
			return n
	elif screen == "roll_adv":
		r.natural = 20
		r.dice = [6, 20]
	panel.present(r, 2, reroll)
