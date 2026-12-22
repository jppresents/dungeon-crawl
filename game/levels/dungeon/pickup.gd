class_name Pickup
extends Node2D
## Liegt am Boden und wird durch Berühren eingesammelt: Schlüssel oder Herz.

signal collected

const REACH := 16.0

var player: Player
var key := RoomPlan.NONE
## Nur Herzen: so viele Leben kommen zurück.
var heal := 0


func _physics_process(_delta: float) -> void:
	if player.is_dead() or global_position.distance_to(player.global_position) > REACH:
		return
	# Volle Leben: Das Herz bleibt für später liegen.
	if heal > 0 and player.health >= player.max_health:
		return
	player.health = mini(player.max_health, player.health + heal)
	collected.emit()
	queue_free()


func _draw() -> void:
	draw_circle(Vector2(0, 5), 8, Color(0, 0, 0, 0.3))
	if key != RoomPlan.NONE:
		var tint := Door.key_color(key)
		draw_arc(Vector2(-5, 0), 4, 0, TAU, 16, tint, 2.5)
		draw_line(Vector2(-1, 0), Vector2(9, 0), tint, 2.5)
		draw_line(Vector2(8, 0), Vector2(8, 5), tint, 2.5)
		return
	var size := 5.0 if heal > 1 else 3.5
	var tint := Color("ff6b6b")
	draw_circle(Vector2(-size * 0.8, -size * 0.5), size, tint)
	draw_circle(Vector2(size * 0.8, -size * 0.5), size, tint)
	draw_colored_polygon(PackedVector2Array([
		Vector2(-size * 1.7, 0), Vector2(size * 1.7, 0), Vector2(0, size * 2)]), tint)
