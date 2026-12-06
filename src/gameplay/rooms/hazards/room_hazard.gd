@abstract
class_name RoomHazard
extends Node2D
## Base for room hazards (rooms-and-floors.md "Hazards"). A hazard hurts every
## [Hurtbox] it touches: the player gets a saving throw unless rolling (roll
## i-frames avoid hazard damage and call no save), enemies get no save.
## Damage always goes through [method Hurtbox.receive] (control manifest 16).

## Emitted after a player save is rolled.
signal save_rolled(result: RollResult, damage: int)

var rules: HazardRules
var ctx: HazardContext
## The grid cells this instance covers (one horizontal run).
var cells: Array[Vector2i] = []


## Wires the hazard. Subclasses build their nodes in [method _build].
func setup(p_rules: HazardRules, p_ctx: HazardContext, p_cells: Array[Vector2i]) -> void:
	rules = p_rules
	ctx = p_ctx
	cells = p_cells
	_build()


@abstract func _build() -> void


## Width of the run in pixels.
func run_width_px() -> float:
	return float(cells.size() * RoomLayout.TILE_PX)


## Top-left pixel of the run.
func run_origin_px() -> Vector2:
	return Vector2(cells[0] * RoomLayout.TILE_PX)


## Makes an Area2D on the hazard layer that sees player and enemy hurtboxes.
func make_area(rect: Rect2) -> Area2D:
	var area := Area2D.new()
	area.collision_layer = PhysicsLayers.HAZARD
	area.collision_mask = PhysicsLayers.PLAYER_HURTBOX | PhysicsLayers.ENEMY_HURTBOX
	area.monitorable = false
	var shape := CollisionShape2D.new()
	var box := RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	shape.position = rect.get_center()
	area.add_child(shape)
	add_child(area)
	return area


## Hurtboxes currently inside [param area].
static func hurtboxes_in(area: Area2D) -> Array[Hurtbox]:
	var out: Array[Hurtbox] = []
	for a: Area2D in area.get_overlapping_areas():
		var hb: Hurtbox = a as Hurtbox
		if hb != null and hb.team != &"neutral":
			out.append(hb)
	return out


## Applies this hazard to [param hb]: a save for the player, flat damage to
## enemies. [param key] picks the damage field. Returns the damage dealt.
func strike(hb: Hurtbox, key: String = "damage", knock: Vector2 = Vector2.ZERO) -> int:
	if hb.team == &"player":
		if hb.invulnerable:
			return rules.rolling_damage()
		var result: RollResult = ctx.d20.roll_save(rules.save_stat(), ctx.stat(rules.save_stat()), rules.save_dc()) if ctx.d20 != null else null
		var saved: bool = result != null and result.success
		var dmg: int = rules.player_damage(saved, key)
		if result != null:
			_show_save(hb, result, dmg)
			if ctx.on_roll.is_valid():
				ctx.on_roll.call(result)
			save_rolled.emit(result, dmg)
		if dmg > 0:
			_deliver(hb, dmg, knock)
		return dmg
	var enemy_dmg: int = rules.enemy_damage() if key == "damage" else rules.base_damage(key)
	_deliver(hb, enemy_dmg, knock)
	return enemy_dmg


func _deliver(hb: Hurtbox, dmg: int, knock: Vector2) -> void:
	var info := HitInfo.new()
	info.damage = dmg
	info.source = self
	info.knockback = knock
	info.team = &"hazard"
	info.element = StringName(rules.hazard_id)
	info.tags = [&"hazard"] as Array[StringName]
	if hb.receive(info) and hb.team == &"player" and ctx.on_hit_stop.is_valid():
		ctx.on_hit_stop.call(rules.shared("hit_stop_s"))


## The save result above the target for save_popup_s: d20, modifier and DC
## (rooms-and-floors.md UI Requirements).
func _show_save(hb: Hurtbox, r: RollResult, dmg: int) -> void:
	var label := Label.new()
	var plus: String = "+" if r.modifier >= 0 else "-"
	var verdict: String = "SAVED" if r.success else "FAILED"
	label.text = "d20 %d %s %d vs DC %d  %s" % [r.natural, plus, absi(r.modifier), r.dc, verdict]
	if dmg == 0 and r.success:
		label.text += "  no harm"
	# Micro role at the player's Text size, outlined world text; the verdict
	# colour is the semantic one made readable against its Ink outline.
	UiThemeBuilder.style_world_label(label, &"micro",
		UiPalette.semantic_text(&"success" if r.success else &"failure", UiPalette.INK, UiThemeBuilder.live_colourblind()))
	label.z_index = 50
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	get_parent().add_child(label)
	label.size = label.get_combined_minimum_size()
	label.global_position = hb.global_position + Vector2(-roundf(label.size.x / 2.0), -64)
	var t: Tween = label.create_tween()
	t.tween_property(label, "global_position:y", label.global_position.y - 14, rules.shared("save_popup_s", 1.0)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.parallel().tween_property(label, "modulate:a", 0.0, rules.shared("save_popup_s", 1.0) * 0.4).set_delay(rules.shared("save_popup_s", 1.0) * 0.6)
	t.tween_callback(label.queue_free)
