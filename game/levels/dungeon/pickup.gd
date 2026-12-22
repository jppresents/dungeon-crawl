class_name Pickup
extends Node2D
## Liegt am Boden und wird durch Berühren eingesammelt: Schlüssel oder Kern.

signal collected

const KEY := preload("res://assets/key.png")
const CORE_SMALL := preload("res://assets/core_small.png")
const CORE_LARGE := preload("res://assets/core_large.png")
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
	PixelArt.draw_shadow(canvas, Vector2(0, 7), 7)


func _draw_icon(canvas: Node2D) -> void:
	if key != RoomPlan.NONE:
		draw_key(canvas, key)
		return
	# Glühender Kern wie in der Brust des Golems, in der Form der Lebensanzeige.
	PixelArt.draw(canvas, CORE_LARGE if heal > 1 else CORE_SMALL)


## Mitte im Ursprung. Auch für Karte und Anzeige.
static func draw_key(canvas: CanvasItem, which: int, alpha := 1.0) -> void:
	PixelArt.draw(canvas, KEY, Vector2.ZERO, Color(Door.key_color(which), alpha))
