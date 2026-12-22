class_name Portal
extends Node2D
## Löst beim Betreten aus. Wer beim Erscheinen oder Ankommen schon darauf steht,
## muss erst heruntertreten.

signal entered

const REACH := 14.0

var player: Player
var color := Color("9b8cff")

var _armed := false
var _time := 0.0


func _physics_process(_delta: float) -> void:
	var touching := global_position.distance_to(player.global_position) <= REACH
	if not touching:
		_armed = true
	elif _armed and not player.is_dead():
		_armed = false
		entered.emit()


func disarm() -> void:
	_armed = false


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 16, Color(color, 0.25))
	draw_arc(Vector2.ZERO, 16, 0, TAU, 32, color, 2.0)
	draw_arc(Vector2.ZERO, 10, _time * 2.0, _time * 2.0 + 4.0, 24, color, 2.0)
