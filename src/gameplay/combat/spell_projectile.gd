class_name SpellProjectile
extends Area2D
## The player's Firebolt (combat.md R7): flies at [member velocity], stops on
## the first enemy hurtbox or solid wall, lives [member life_s]. Its d20 was
## rolled at launch and rides in [member info]. Freezes during hit-stop when
## given the owner's [member clock]. Layers from [PhysicsLayers].
##
## Usage:
## [codeblock]
## var bolt: SpellProjectile = SpellProjectile.create(info, dir * speed, radius, life)
## room.add_child(bolt)
## [/codeblock]

## Hit an enemy hurtbox; [param at] is the impact point.
signal hit_landed(target: Hurtbox, info: HitInfo, at: Vector2)
## Hit a wall or ran out of life.
signal expired(at: Vector2)

const SCENE_PATH: String = "res://src/gameplay/combat/projectile.tscn"

var info: HitInfo = null
var velocity: Vector2 = Vector2.ZERO
var radius: float = 16.0
var life_s: float = 1.5
var clock: CombatClock = null
var _age: float = 0.0
var _done: bool = false
var _trail: PackedVector2Array = []


## Builds a projectile from its scene (or bare when the scene is missing).
static func create(hit: HitInfo, vel: Vector2, p_radius: float, p_life: float) -> SpellProjectile:
	var p: SpellProjectile
	if ResourceLoader.exists(SCENE_PATH):
		p = (load(SCENE_PATH) as PackedScene).instantiate() as SpellProjectile
	else:
		p = SpellProjectile.new()
	p.info = hit
	p.velocity = vel
	p.radius = p_radius
	p.life_s = p_life
	return p


func _ready() -> void:
	collision_layer = PhysicsLayers.PLAYER_HITBOX
	collision_mask = PhysicsLayers.ENEMY_HURTBOX | PhysicsLayers.WORLD_SOLID
	monitorable = false
	var shape: CollisionShape2D = get_node_or_null(^"Shape") as CollisionShape2D
	if shape == null:
		shape = CollisionShape2D.new()
		shape.name = "Shape"
		add_child(shape)
	var circle := CircleShape2D.new()
	circle.radius = radius
	shape.shape = circle
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _physics_process(delta: float) -> void:
	if _done:
		return
	if clock != null and clock.is_stopped():
		return
	_age += delta
	global_position += velocity * delta
	_trail.append(global_position)
	if _trail.size() > 6:
		_trail.remove_at(0)
	queue_redraw()
	if _age >= life_s:
		_finish(global_position, false)


func _on_area_entered(area: Area2D) -> void:
	if _done or info == null:
		return
	var hb: Hurtbox = area as Hurtbox
	if hb == null:
		return
	if hb.receive(info):
		hit_landed.emit(hb, info, global_position)
		_finish(global_position, true)


func _on_body_entered(_body: Node2D) -> void:
	if not _done:
		_finish(global_position, false)


func _finish(at: Vector2, _landed: bool) -> void:
	_done = true
	set_deferred(&"monitoring", false)
	if not _landed:
		expired.emit(at)
	queue_free()


func _draw() -> void:
	var dir: float = signf(velocity.x) if velocity.x != 0.0 else 1.0
	for i: int in _trail.size():
		var k: float = float(i + 1) / float(_trail.size() + 1)
		var c := CombatPalette.FLAME
		c.a = 0.25 + 0.5 * k
		draw_circle(_trail[i] - global_position, radius * 0.25 + radius * 0.35 * k, c)
	var pulse: float = 1.0 + 0.12 * sin(_age * 40.0)
	draw_circle(Vector2.ZERO, radius * 0.75 * pulse, CombatPalette.FLAME)
	draw_circle(Vector2(dir * 2.0, 0), radius * 0.5, CombatPalette.GOLD)
	draw_circle(Vector2(dir * 3.0, -1), radius * 0.28, CombatPalette.SPARK)
