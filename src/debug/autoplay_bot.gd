class_name AutoplayBot
extends Node
## Debug-only autoplay bot (QA evidence, coding-standards "a parse check is
## not a run"): drives whole nights from the title through the tavern, the
## map, every node type, bosses, act transitions, death or victory, the
## results and back to the tavern, with real inputs in combat and the
## scenes' own buttons and public methods elsewhere. It logs every scene
## change and outcome and saves a screenshot per scene.
##
## Started by [code]SceneRouter[/code] in debug builds when the user
## arguments contain [code]--autoplay[/code]:
## [codeblock]
## godot --path . --rendering-driver opengl3 -- --autoplay --seconds=600 --shots=production/qa/evidence/autoplay
## [/codeblock]
## Options: [code]--seconds=N[/code] (quit after N seconds, default 600),
## [code]--shots=DIR[/code] (screenshots, default user://autoplay_shots),
## [code]--runs=N[/code] (stop after N finished runs, default 2),
## [code]--guard-until-boss[/code] (the first run's player cannot drop below
## 1 HP before the Act 1 boss, so one run always reaches it).
## Saves go to [code]user://autoplay/[/code], started fresh, so the real
## profile is never touched.

const SAVE_DIR: String = "user://autoplay/"
const TICK_S: float = 0.35

var seconds_limit: float = 600.0
var shots_dir: String = ""
var runs_target: int = 2
var guard_until_boss: bool = false

var _t: float = 0.0
var _scene: StringName = &""
var _scene_t: float = 0.0
var _gen: int = 0
var _shot_index: int = 0
var _visits: Dictionary = {}
var _runs_done: int = 0
var _act1_boss_reached: bool = false
var _bosses: Array[String] = []
var _held: Dictionary = {}
var _tap_left: Dictionary = {}
var _last_x: float = 0.0
var _stuck_t: float = 0.0
var _jump_t: float = 0.0
var _air_jump_ready: bool = false
var _roll_cd: float = 0.0
var _attack_cd: float = 0.0
var _item_cd: float = 0.0
var _errors: int = 0
var _summary: Array[String] = []
var _quitting: bool = false
var _last_node_log: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seconds="):
			seconds_limit = maxf(10.0, a.trim_prefix("--seconds=").to_float())
		elif a.begins_with("--shots="):
			shots_dir = a.trim_prefix("--shots=")
		elif a.begins_with("--runs="):
			runs_target = maxi(1, a.trim_prefix("--runs=").to_int())
		elif a == "--guard-until-boss":
			guard_until_boss = true
	if shots_dir == "":
		shots_dir = "user://autoplay_shots"
	if not shots_dir.begins_with("user://") and not shots_dir.begins_with("res://") and not shots_dir.is_absolute_path():
		shots_dir = "res://" + shots_dir
	shots_dir = ProjectSettings.globalize_path(shots_dir)
	DirAccess.make_dir_recursive_absolute(shots_dir)
	_isolate_saves()
	SceneRouter.scene_changed.connect(_on_scene_changed)
	_log("start seconds=%d shots=%s runs=%d guard=%s" % [int(seconds_limit), shots_dir, runs_target, guard_until_boss])


## Points the save service at a private, emptied folder before boot loads.
func _isolate_saves() -> void:
	var abs_dir: String = ProjectSettings.globalize_path(SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(abs_dir)
	var d: DirAccess = DirAccess.open(abs_dir)
	if d != null:
		for f: String in d.get_files():
			d.remove(f)
	SaveService.store.dir = SAVE_DIR


func _log(text: String) -> void:
	print("AUTOPLAY t=%6.1f %s" % [_t, text])


func _process(delta: float) -> void:
	_t += delta
	_scene_t += delta
	if _t >= seconds_limit and not _quitting:
		_finish("time limit")


func _finish(reason: String) -> void:
	_quitting = true
	_release_all()
	_log("done (%s): runs_finished=%d act1_boss_reached=%s bosses=%s scenes=%s" % [
		reason, _runs_done, _act1_boss_reached, _bosses, _visits])
	for s: String in _summary:
		_log("summary " + s)
	get_tree().quit()


# --- Scene changes ---------------------------------------------------------------

func _on_scene_changed(id: StringName) -> void:
	_gen += 1
	_scene = id
	_scene_t = 0.0
	_stuck_t = 0.0
	_release_all()
	_visits[String(id)] = int(_visits.get(String(id), 0)) + 1
	var run: RunData = RunState.data
	_log("scene %s run=%d act=%d row=%d hp=%d/%d gold=%d lvl=%d luck=%d relics=%d status=%s" % [
		id, run.run_id, run.act, run.row, run.hp, run.max_hp, run.gold, run.level, run.luck, run.relics.size(), run.status])
	_drive(id, _gen)


func _alive(gen: int) -> bool:
	return gen == _gen and not _quitting and is_inside_tree()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	if img == null:
		return
	_shot_index += 1
	var path: String = shots_dir.path_join("%03d_%s.png" % [_shot_index, tag])
	var err: Error = img.save_png(path)
	_log("shot %s (%s)" % [path.get_file(), error_string(err)])


func _drive(id: StringName, gen: int) -> void:
	await _wait(1.2)
	if not _alive(gen):
		return
	await _shot(String(id))
	if not _alive(gen):
		return
	match id:
		&"title":
			await _title(gen)
		&"tavern":
			await _tavern(gen)
		&"run_map":
			await _map(gen)
		&"combat_room", &"boss_room":
			await _combat(gen)
		&"event":
			await _event(gen)
		&"merchant":
			await _merchant(gen)
		&"hearth":
			await _press_loop(gen, ["Rest", "Continue"])
		&"treasure":
			await _press_loop(gen, ["Open the chest", "Pick the lock", "Force it", "Take", "Continue"])
		&"run_results":
			await _results(gen)
		&"ending":
			await _wait(1.0)


# --- Buttons ---------------------------------------------------------------------

## Every visible, enabled button in the current scene (pause menus excluded).
func _buttons() -> Array[Button]:
	var out: Array[Button] = []
	var root: Node = get_tree().current_scene
	if root == null:
		return out
	for n: Node in root.find_children("*", "Button", true, false):
		var b := n as Button
		if b == null or b.disabled or not b.is_visible_in_tree():
			continue
		if _under_pause(b):
			continue
		out.append(b)
	return out


func _under_pause(n: Node) -> bool:
	var p: Node = n.get_parent()
	while p != null:
		if p is PauseMenu:
			return true
		if p is CanvasLayer and not (p as CanvasLayer).visible:
			return true
		p = p.get_parent()
	return false


## Presses the first button whose text contains one of [param wanted] (in
## order of preference). Returns the text pressed or "".
func _press_any(wanted: Array) -> String:
	var all: Array[Button] = _buttons()
	for w: Variant in wanted:
		for b: Button in all:
			var label: String = (b.text + " " + String(b.accessibility_name)).strip_edges()
			if label.to_lower().contains(str(w).to_lower()):
				b.pressed.emit()
				return label
	return ""


## Roll panels block their screen: keep or continue whenever one shows.
func _settle_roll_panel() -> bool:
	var pressed: String = _press_any(["Keep result", "Accept"])
	if pressed == "":
		for b: Button in _buttons():
			var n: Node = b
			var in_panel: bool = false
			while n != null:
				if n is RollPanel or n is EventRollPanel:
					in_panel = true
					break
				n = n.get_parent()
			if in_panel and b.text.to_lower().contains("continue"):
				b.pressed.emit()
				pressed = b.text
				break
	if pressed != "":
		_log("roll panel: %s" % pressed)
		return true
	return false


## Presses buttons by preference until the scene changes.
func _press_loop(gen: int, wanted: Array) -> void:
	while _alive(gen):
		await _wait(TICK_S * 2.0)
		if not _alive(gen) or SceneRouter.is_transitioning():
			continue
		if _settle_roll_panel():
			continue
		var pressed: String = _press_any(wanted)
		if pressed != "":
			_log("%s: pressed '%s'" % [_scene, pressed])
		elif _scene_t > 20.0:
			var all: Array[Button] = _buttons()
			if not all.is_empty():
				_log("%s: fallback press '%s'" % [_scene, all[0].text])
				all[0].pressed.emit()
		if _scene_t > 45.0:
			_soft_lock("no way out of %s" % _scene)
			return


func _soft_lock(text: String) -> void:
	_errors += 1
	_log("SOFTLOCK " + text)
	_summary.append("softlock: " + text)
	_finish("soft lock")


# --- Title, results ----------------------------------------------------------------

func _title(gen: int) -> void:
	if _runs_done >= runs_target:
		_finish("target runs finished")
		return
	await _wait(0.6)
	if not _alive(gen):
		return
	var title: Node = get_tree().current_scene
	var b: Button = title.get_node_or_null(^"%NewNight") as Button
	if b != null:
		_log("title: New night")
		b.pressed.emit()
	else:
		await _press_loop(gen, ["New night"])


func _results(gen: int) -> void:
	var r: Dictionary = RunState.data.last_result
	_runs_done += 1
	_summary.append("run %d: %s act %d row %d level %d kills %d embers %d bosses %s killed_by '%s'" % [
		int(r.get("run_id", 0)), r.get("outcome", "?"), int(r.get("act", 0)), int(r.get("row", 0)), int(r.get("level", 0)),
		int(r.get("kills", 0)), int(r.get("embers", 0)), r.get("bosses_beaten", []), r.get("killed_by", "")])
	_log("results: %s" % _summary.back())
	for id: Variant in r.get("bosses_beaten", []):
		_bosses.append(str(id))
	await _wait(1.5)
	if _alive(gen):
		await _press_loop(gen, ["Back to the tavern"])


# --- Tavern ------------------------------------------------------------------------

func _tavern(gen: int) -> void:
	var view: TavernView = get_tree().current_scene as TavernView
	if view == null:
		return
	await _wait(1.0)
	_log("tavern: embers=%d runs_started=%d last_run=%s killer=%s" % [Profile.data.embers,
		view.flags.get_int("runs_started"), view.flags.get_string("last_run.result"), view.flags.get_string("last_run.killer")])
	if _runs_done >= runs_target:
		# Talk once more so the log shows the patrons reacting, then stop.
		await _talk(view, gen, "tobin")
		await _talk(view, gen, "mara")
		if _alive(gen):
			_finish("target runs finished")
		return
	# Talk to one patron (the dialogue reacts to the last night).
	await _talk(view, gen, "mara" if view.flags.get_int("runs_started") == 0 else "tobin")
	if not _alive(gen):
		return
	if view.flags.get_string("background").is_empty():
		var bg: Array[Dictionary] = view.unlocks.unlocked_backgrounds()
		if not bg.is_empty():
			view.director.choose_background(str(bg[0]["id"]))
			_log("tavern: background %s" % bg[0]["id"])
	# Tonight's Tale through the board panel.
	view._open_panel("tales")
	await _wait(1.0)
	if not _alive(gen):
		return
	await _shot("tavern_tales")
	var offer: Array = view.director.offer()
	if not offer.is_empty():
		view.director.choose_tale(str(offer[0]))
		_log("tavern: tale %s (offer %s)" % [offer[0], offer])
	_dismiss_panels(view)
	await _wait(0.5)
	# The Fortune Roll with Ysolde.
	var panel: TavernPanel = view._open_panel("fortune")
	if panel is FortunePanel:
		(panel as FortunePanel).throw_now()
	var waited: float = 0.0
	while _alive(gen) and not view.fortune.has_result() and waited < 6.0:
		await _wait(0.25)
		waited += 0.25
	await _wait(2.5)
	if not _alive(gen):
		return
	await _shot("tavern_fortune")
	_log("tavern: fortune %s" % view.fortune.pending())
	for i: int in 4:
		if _press_any(["Let it stand", "Done"]) == "":
			break
		await _wait(0.5)
	_dismiss_panels(view)
	await _wait(0.5)
	_log("tavern: missing=%s" % [view.director.missing(view.fortune)])
	# Walk to the cellar door and press interact (a real input).
	var player: Node2D = view._player
	player.position.x = view._station_x("cellar") - 6.0
	await _wait(0.4)
	_tap(&"interact")
	await _wait(3.0)
	if _alive(gen) and _scene == &"tavern":
		_log("tavern: cellar did not open, calling _cellar()")
		view._cellar()


func _dismiss_panels(view: TavernView) -> void:
	for n: Node in view.find_children("*", "TavernPanel", true, false):
		(n as TavernPanel).dismiss()


func _talk(view: TavernView, gen: int, who: String) -> void:
	view._player.position.x = view._station_x(who) - 24.0
	await _wait(0.4)
	_tap(&"interact")
	await _wait(0.4)
	if view._talking == "":
		view._interact(who)
	var lines: int = 0
	var guard: float = 0.0
	var last_text: String = ""
	var shot_taken: bool = false
	while _alive(gen) and view._talking != "" and guard < 30.0:
		var cur: Dictionary = view.runner.current()
		var text: String = str(cur.get("text", ""))
		if text != "" and text != last_text:
			last_text = text
			lines += 1
			_log("dialogue %s [%s]: %s" % [who, cur.get("id", ""), text])
		if view._view.is_typing():
			await _wait(0.6)
			if not shot_taken:
				await _shot("dialogue_" + who)
				shot_taken = true
			view._view.complete_line()
		elif view._view.is_choosing():
			var count: int = (cur.get("choices", []) as Array).size()
			var pick: int = 0
			if not view._service_menu.is_empty():
				pick = view._service_menu.size() - 1
			_log("dialogue %s: choice %d of %d" % [who, pick, maxi(count, view._service_menu.size())])
			view._on_choice(pick)
		else:
			view._view._accept()
		await _wait(0.35)
		guard += 0.35
	if view._talking != "":
		_log("dialogue %s: closing after %d lines" % [who, lines])
		view._end_talk()


# --- Map ---------------------------------------------------------------------------

func _map(gen: int) -> void:
	var map: Node = get_tree().current_scene
	while _alive(gen):
		await _wait(TICK_S * 2.0)
		if not _alive(gen) or SceneRouter.is_transitioning():
			continue
		var panel: LevelUpPanel = map.get("_panel") as LevelUpPanel
		if panel != null and panel.is_open():
			var choice: Dictionary = RunState.flow.pending_choice()
			var options: Array = choice.get("available", choice.get("options", []))
			var pick: String = str(options[0]) if not options.is_empty() else ""
			_log("map: %s choice -> '%s' of %s" % [choice.get("kind", "?"), pick, options])
			await _shot("levelup_" + str(choice.get("kind", "")))
			panel.call(&"_on_pressed", pick)
			continue
		var view: MapView = map.get("_view") as MapView
		if view == null or view.input_locked:
			if _scene_t > 30.0:
				_soft_lock("map input stays locked")
				return
			continue
		var nodes: Array[MapNode] = RunState.flow.reachable_nodes()
		if nodes.is_empty():
			if _scene_t > 15.0:
				_soft_lock("map has no reachable node (phase %s, choice %s)" % [RunState.data.phase, RunState.flow.pending_choice()])
				return
			continue
		var pick: MapNode = _pick_node(nodes)
		_last_node_log = "%s r%d %s %s" % [pick.id(), pick.row, pick.type, pick.content.get("event_id", pick.content.get("boss_id", pick.content.get("room_id", "")))]
		_log("map: choose %s (options %s)" % [_last_node_log, nodes.map(func(n: MapNode) -> String: return "%s:%s" % [n.id(), n.type])])
		if pick.type == MapNode.BOSS and RunState.data.act == 1:
			_act1_boss_reached = true
		view.node_chosen.emit(pick.id())
		return


## Prefers a Hearth when hurt, then events and treasure, then fights.
func _pick_node(nodes: Array[MapNode]) -> MapNode:
	var run: RunData = RunState.data
	var hurt: bool = run.hp < run.max_hp / 2
	var order: Array[StringName] = [MapNode.TREASURE, MapNode.EVENT, MapNode.MERCHANT, MapNode.FIGHT, MapNode.HEARTH, MapNode.ELITE]
	if hurt:
		order = [MapNode.HEARTH, MapNode.MERCHANT, MapNode.TREASURE, MapNode.EVENT, MapNode.FIGHT, MapNode.ELITE]
	for t: StringName in order:
		for n: MapNode in nodes:
			if n.type == t:
				return n
	return nodes[0]


# --- Event, merchant ------------------------------------------------------------------

func _event(gen: int) -> void:
	var scene: Node = get_tree().current_scene
	var chosen: bool = false
	while _alive(gen):
		await _wait(TICK_S * 2.0)
		if not _alive(gen) or SceneRouter.is_transitioning():
			continue
		if _settle_roll_panel():
			continue
		var box: Container = scene.get("_choices") as Container
		if not chosen and box != null and box.is_visible_in_tree():
			for c: Node in box.get_children():
				var b := c as Button
				if b != null and not b.disabled and b.visible:
					_log("event %s: choose '%s'" % [RunState.data.node_state.get("event_id", "?"), b.text.replace("\n", " ")])
					b.pressed.emit()
					chosen = true
					break
			if chosen:
				continue
		var pressed: String = _press_any(["Continue", "Fight!", "Next hand"])
		if pressed != "":
			_log("event: pressed '%s'" % pressed)
			if pressed == "Next hand":
				chosen = false
			continue
		# A pending pick (stat or spell scroll): first offered button.
		var result_box: Container = scene.get("_result_box") as Container
		if result_box != null:
			var picks: Array[Node] = result_box.find_children("*", "Button", true, false)
			if not picks.is_empty() and not (picks[0] as Button).disabled:
				_log("event: pick '%s'" % (picks[0] as Button).text)
				(picks[0] as Button).pressed.emit()
				continue
		if _scene_t > 45.0:
			_soft_lock("event %s never finished" % RunState.data.node_state.get("event_id", "?"))
			return


func _merchant(gen: int) -> void:
	var scene: Node = get_tree().current_scene
	await _wait(0.6)
	var shop: MerchantStock = scene.get("_shop") as MerchantStock
	if shop != null:
		for slot: int in 12:
			if shop.unavailable_reason(slot).is_empty() and shop.display_name(slot) != "":
				_log("merchant: buy %s for %d (gold %d)" % [shop.display_name(slot), shop.price_of(slot), RunState.data.gold])
				scene.call(&"_on_card", slot)
				await _wait(0.6)
				_press_any(["Buy"])
				await _wait(0.6)
				break
	await _press_loop(gen, ["Leave"])


# --- Combat ----------------------------------------------------------------------------

func _combat(gen: int) -> void:
	var room: Node = get_tree().current_scene
	var run: RunData = RunState.data
	var kind: String = str(run.node_state.get("kind", ""))
	_log("combat: %s room=%s boss=%s" % [kind, room.get("room_id"), run.node_state.get("boss_id", "")])
	var shot_mid: bool = false
	while _alive(gen):
		await _wait(0.5)
		if not _alive(gen):
			return
		if not shot_mid and _scene_t > 7.0:
			shot_mid = true
			await _shot("%s_fight" % kind)
		if int(_scene_t * 2.0) % 10 == 0:
			_combat_status(room)
		if _scene_t > 240.0:
			_soft_lock("combat in %s lasted over 240 s (alive %d)" % [room.get("room_id"), (room.get("_alive") as Array).size()])
			return


func _combat_status(room: Node) -> void:
	var player: Node2D = room.get("_player") as Node2D
	if player == null or not is_instance_valid(player):
		return
	var alive: Array = room.get("_alive") as Array
	var t: Node2D = _nearest_enemy(room, player)
	var h: Health = player.get(&"health") as Health
	_log("combat status hp=%d pos=%s alive=%d target=%s at %s" % [h.hp if h != null else -1, player.global_position.round(),
		alive.size(), str(t.get(&"enemy_id")) if t != null else "-", t.global_position.round() if t != null else Vector2.ZERO])


func _physics_process(delta: float) -> void:
	_update_taps()
	if _quitting or not (_scene == &"combat_room" or _scene == &"boss_room") or SceneRouter.is_transitioning():
		return
	var room: Node = get_tree().current_scene
	if room == null or get_tree().paused:
		return
	var player: Node2D = room.get("_player") as Node2D
	if player == null or not is_instance_valid(player):
		return
	_roll_cd = maxf(0.0, _roll_cd - delta)
	_attack_cd = maxf(0.0, _attack_cd - delta)
	_item_cd = maxf(0.0, _item_cd - delta)
	_jump_t = maxf(0.0, _jump_t - delta)
	var health: Health = player.get(&"health") as Health
	if health == null or health.hp <= 0:
		_release_all()
		return
	if guard_until_boss and _runs_done == 0 and not _act1_boss_reached and health.hp < health.max_hp / 3:
		health.heal(health.max_hp)
	if health.hp < health.max_hp * 0.35 and _item_cd <= 0.0:
		_item_cd = 3.0
		_tap(&"use_item")
	var target: Node2D = _nearest_enemy(room, player)
	var goal: Vector2
	var fighting: bool = target != null
	if fighting:
		goal = target.global_position
	else:
		var built: Dictionary = room.get("_built")
		var exit: RoomDoor = built.get("exit") as RoomDoor if built != null else null
		if exit == null:
			_release_all()
			return
		goal = exit.centre() + Vector2(0, 16)
	var dx: float = goal.x - player.global_position.x
	var dy: float = goal.y - player.global_position.y
	var reach: float = 34.0 if fighting else 4.0
	# Roll away from a tell.
	if fighting and _roll_cd <= 0.0 and absf(dx) < 90.0 and _is_telling(target):
		_hold(&"move_left", dx > 0.0)
		_hold(&"move_right", dx < 0.0)
		_tap(&"dash")
		_roll_cd = 1.1
		return
	_hold(&"move_right", dx > reach)
	_hold(&"move_left", dx < -reach)
	if fighting and absf(dx) <= reach + 14.0 and absf(dy) < 48.0 and _attack_cd <= 0.0:
		_tap(&"heavy" if (Engine.get_physics_frames() % 7) == 0 else &"attack")
		_attack_cd = 0.18
	# Jump to platforms, over walls, or when stuck.
	var moved: float = absf(player.global_position.x - _last_x)
	_last_x = player.global_position.x
	_stuck_t = _stuck_t + delta if moved < 0.2 and absf(dx) > reach + 2.0 else 0.0
	var body := player as CharacterBody2D
	var wall: bool = body != null and body.is_on_wall()
	var floor_contact: bool = body == null or body.is_on_floor()
	if _jump_t <= 0.0 and floor_contact and ((dy < -40.0 and absf(dx) < 140.0) or wall or _stuck_t > 0.4):
		_tap(&"jump", 16)
		_jump_t = 0.5
		_air_jump_ready = dy < -90.0 or wall
		_stuck_t = 0.0
	elif _air_jump_ready and body != null and not floor_contact and body.velocity.y >= -20.0:
		# Double jump at the apex to reach the high shelves.
		_tap(&"jump", 14)
		_air_jump_ready = false
	if dy > 40.0 and absf(dx) < 60.0 and _jump_t <= 0.0 and floor_contact:
		_hold(&"move_down", true)
		_tap(&"jump", 4)
		_jump_t = 0.6
	elif dy <= 40.0:
		_hold(&"move_down", false)


func _nearest_enemy(room: Node, player: Node2D) -> Node2D:
	var best: Node2D = null
	var best_d: float = INF
	var alive: Variant = room.get("_alive")
	if not (alive is Array):
		return null
	for e: Variant in alive:
		var body := e as Node2D
		if body == null or not is_instance_valid(body):
			continue
		if body.has_method(&"is_dead") and bool(body.call(&"is_dead")):
			continue
		var d: float = body.global_position.distance_to(player.global_position)
		if d < best_d:
			best_d = d
			best = body
	return best


func _is_telling(body: Node2D) -> bool:
	var brain: Variant = body.get(&"brain")
	if brain == null:
		return false
	return int((brain as Object).get(&"state")) == EnemyBrain.State.WINDUP


# --- Input -----------------------------------------------------------------------------

## Real input: an InputEventAction goes through the whole input pipeline
## (_input, _unhandled_input and the polled action state alike).
func _send(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = 1.0 if pressed else 0.0
	Input.parse_input_event(ev)


func _hold(action: StringName, on: bool) -> void:
	if on and not _held.has(action):
		_send(action, true)
		_held[action] = true
	elif not on and _held.has(action):
		_send(action, false)
		_held.erase(action)


func _tap(action: StringName, frames: int = 2) -> void:
	_send(action, true)
	_tap_left[action] = frames


func _update_taps() -> void:
	for a: StringName in _tap_left.keys():
		_tap_left[a] = int(_tap_left[a]) - 1
		if int(_tap_left[a]) <= 0:
			_tap_left.erase(a)
			if not _held.has(a):
				_send(a, false)


func _release_all() -> void:
	for a: StringName in _held.keys():
		_send(a, false)
	_held.clear()
	for a: StringName in _tap_left.keys():
		_send(a, false)
	_tap_left.clear()
