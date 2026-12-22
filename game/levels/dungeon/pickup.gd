class_name Pickup
extends Node2D
## Liegt am Boden und wird durch Berühren eingesammelt: Schlüssel oder Kern.

signal collected

const REACH := 16.0

var player: Player
var key := RoomPlan.NONE
## Nur Kerne: so viele Leben kommen zurück.
var heal := 0

var _time := 0.0
var _icon: Node2D


func _ready() -> void:
	add_child(Glow.layer(_draw_shadow))
	_icon = Glow.layer(_draw_icon)
	add_child(_icon)
	add_child(Glow.light(Glow.SMALL, Door.key_color(key) if key != RoomPlan.NONE else Glow.GOLD, 0.9))


func _physics_process(_delta: float) -> void:
	if player.is_dead() or global_position.distance_to(player.global_position) > REACH:
		return
	# Volle Leben: Der Kern bleibt für später liegen.
	if heal > 0 and player.health >= player.max_health:
		return
	player.health = mini(player.max_health, player.health + heal)
	collected.emit()
	queue_free()


func _process(delta: float) -> void:
	_time += delta
	_icon.position.y = roundf(sin(_time * 3.0) * 1.5) - 4.0


func _draw_shadow(canvas: Node2D) -> void:
	canvas.draw_set_transform(Vector2(0, 7), 0.0, Vector2(1, 0.5))
	canvas.draw_circle(Vector2.ZERO, 7, Color(0, 0, 0.05, 0.45))


func _draw_icon(canvas: Node2D) -> void:
	if key != RoomPlan.NONE:
		draw_key(canvas, key)
		return
	# Glühender Kern wie in der Brust des Golems, in der Form der Lebensanzeige.
	var size := 5.0 if heal > 1 else 3.5
	if heal > 1:
		canvas.draw_arc(Vector2.ZERO, 10, 0, TAU, 24, Color(Glow.GOLD, 0.7), 1.0)
	canvas.draw_rect(Rect2(-Vector2.ONE * (size + 1), Vector2.ONE * (size + 1) * 2), Masonry.OUTLINE)
	canvas.draw_rect(Rect2(-Vector2.ONE * size, Vector2.ONE * size * 2), Glow.GOLD)
	canvas.draw_rect(Rect2(-Vector2.ONE * (size - 2), Vector2.ONE * (size - 2) * 2), Glow.GOLD_BRIGHT)


## Auch für die Karte.
static func draw_key(canvas: CanvasItem, which: int, alpha := 1.0) -> void:
	var tint := Color(Door.key_color(which), alpha)
	canvas.draw_arc(Vector2(-5, 0), 4, 0, TAU, 16, tint, 2.5)
	canvas.draw_line(Vector2(-1, 0), Vector2(9, 0), tint, 2.5)
	canvas.draw_line(Vector2(8, 0), Vector2(8, 5), tint, 2.5)
	canvas.draw_line(Vector2(4, 0), Vector2(4, 4), tint, 2.0)
