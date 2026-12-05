extends CharacterBody2D
## Debug stand-in for PlayerBody and EnemyBody in the UI gallery: the same
## signals and fields the HUD reads, drawn as a palette silhouette.

signal hp_changed(hp: int, max_hp: int)
signal mana_changed(mana: int, max_mana: int)
signal phase_changed(phase: int)
signal killed(body: Node)

var health: Health = Health.new(110)
var mana: int = 30
var max_mana: int = 50
var display_name: String = ""
var enemy_id: String = ""
var is_boss: bool = false
var phase_thresholds: Array = []


func _ready() -> void:
	health.changed.connect(func(hp: int, m: int) -> void: hp_changed.emit(hp, m))
	var body := Polygon2D.new()
	body.color = UiPalette.STEEL if not is_boss else UiPalette.ARCANE
	body.polygon = PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(5, -18), Vector2(0, -24), Vector2(-5, -18)])
	add_child(body)
	var scarf := Polygon2D.new()
	scarf.color = UiPalette.HONEY
	scarf.polygon = PackedVector2Array([Vector2(-5, -16), Vector2(5, -16), Vector2(5, -14), Vector2(-5, -14)])
	add_child(scarf)
