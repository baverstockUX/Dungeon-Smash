# PROTOTYPE - NOT FOR PRODUCTION
# Question: Is moving and fighting in one room fun for 60 seconds?
# Date: 2026-12-05
#
# An archer's arrow: flies straight, hurts the player, breaks on walls and
# floors, and can be cut out of the air by an attack (see player.gd).
extends Node2D

var main
var vel := Vector2.ZERO
var life := 3.0


func _physics_process(delta: float) -> void:
	position += vel * delta
	life -= delta
	var player = main.player
	if not player.dead and player.hurt_rect().has_point(position):
		player.take_damage(10, position.x - vel.x)
		main.remove_arrow(self)
		return
	var gone: bool = life <= 0.0 or position.x < 0.0 or position.x > main.ROOM_W or position.y > main.FLOOR_Y or position.y < -100.0
	if not gone:
		for r in main.solid_rects:
			if r.has_point(position):
				gone = true
				break
	if gone:
		main.spark(position, Color(0.8, 0.7, 0.5))
		main.remove_arrow(self)
		return
	queue_redraw()


func _draw() -> void:
	var dir := vel.normalized()
	draw_line(-dir * 10.0, Vector2.ZERO, Color(0.75, 0.6, 0.4), 1.5)
	draw_line(-dir * 2.0, Vector2.ZERO, Color(0.9, 0.9, 0.95), 2.0)
	draw_line(-dir * 10.0, -dir * 7.0, Color(0.9, 0.3, 0.3), 2.5)
