class_name TrainingDummy
extends Node2D
## A straw training dummy for the player debug arena (not shipped content):
## an enemy-team [Hurtbox] that takes every hit, flashes Candle white for
## combat.md R8's 0.12 s, sways with the knockback and refills when emptied.
## Origin at the feet.

signal struck(info: HitInfo, damage: int)

## Hit points before it refills.
var max_hp: int = 400
var health: Health
var flash_s: float = 0.12
var _flash: float = 0.0
var _sway: float = 0.0
var _sway_v: float = 0.0
var _frozen: float = 0.0
var hurtbox: Hurtbox


func _ready() -> void:
	health = Health.new(max_hp)
	hurtbox = Hurtbox.new()
	hurtbox.name = "Hurtbox"
	hurtbox.team = &"enemy"
	hurtbox.collision_layer = PhysicsLayers.ENEMY_HURTBOX
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 52)
	shape.shape = rect
	shape.position = Vector2(0, -28)
	hurtbox.add_child(shape)
	add_child(hurtbox)
	hurtbox.hurt.connect(_on_hurt)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _on_hurt(info: HitInfo) -> void:
	var dmg: int = info.damage_for(1.0)
	health.apply(dmg)
	if health.is_dead():
		health.heal(max_hp)
	_flash = flash_s
	_sway_v += info.knockback.x * 0.004
	_frozen = info.freeze_s
	struck.emit(info, dmg)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_frozen = maxf(_frozen - delta, 0.0)
	_sway_v += -_sway * 120.0 * delta
	_sway_v *= pow(0.02, delta)
	_sway += _sway_v * delta * 10.0
	_sway = clampf(_sway, -0.3, 0.3)
	queue_redraw()


func _draw() -> void:
	var p := CombatPalette
	var white: bool = _flash > 0.0
	var straw: Color = p.CANDLE if white else p.HONEY
	var straw_dark: Color = p.CANDLE if white else p.OAK
	var cloth: Color = p.CANDLE if white else p.BLOOD
	if _frozen > 0.0 and not white:
		straw = p.ICE
		straw_dark = p.FROST
		cloth = p.DAMP
	# Post and base stay put; the body sways around the post top.
	draw_rect(Rect2(-12, -4, 24, 4), p.INK)
	draw_rect(Rect2(-11, -3, 22, 3), p.DARK_OAK)
	draw_rect(Rect2(-3, -24, 6, 21), p.INK)
	draw_rect(Rect2(-2, -24, 4, 21), p.OAK)
	draw_set_transform(Vector2(0, -22), _sway, Vector2.ONE)
	draw_rect(Rect2(-15, -32, 30, 22), p.INK)
	draw_rect(Rect2(-14, -31, 28, 20), straw)
	draw_rect(Rect2(-14, -25, 28, 4), cloth)
	draw_rect(Rect2(-20, -29, 40, 5), p.INK)
	draw_rect(Rect2(-19, -28, 38, 3), straw_dark)
	draw_circle(Vector2(0, -40), 10.0, p.INK)
	draw_circle(Vector2(0, -40), 9.0, straw)
	draw_rect(Rect2(-4, -42, 2, 2), p.INK)
	draw_rect(Rect2(3, -42, 2, 2), p.INK)
	draw_rect(Rect2(-1, -51, 2, 3), straw_dark)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Health bar.
	var w: float = 36.0
	var k: float = float(health.hp) / float(health.max_hp)
	draw_rect(Rect2(-w / 2 - 1, -70, w + 2, 5), p.INK)
	draw_rect(Rect2(-w / 2, -69, w * k, 3), p.EMBER_RED)
