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
var _glow: Node2D
var _light: PointLight2D


func _ready() -> void:
	_glow = Glow.layer(_draw_glow)
	add_child(_glow)
	_light = Glow.light(Glow.SMALL, color, 1.1)
	add_child(_light)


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
	_light.color = color
	_glow.queue_redraw()


func _draw_glow(canvas: Node2D) -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 2.5)
	canvas.draw_circle(Vector2.ZERO, 16, Color(color, 0.25 + 0.1 * pulse))
	canvas.draw_arc(Vector2.ZERO, 16, 0, TAU, 32, color, 2.0)
	canvas.draw_arc(Vector2.ZERO, 10, _time * 2.0, _time * 2.0 + 4.0, 24, color, 2.0)
	canvas.draw_arc(Vector2.ZERO, 5, -_time * 3.0, -_time * 3.0 + 3.5, 16, Color.WHITE, 1.0)
	for i in 6:
		# Funken, die in den Strudel gezogen werden
		var age := fposmod(_time * 0.6 + i / 6.0, 1.0)
		var spark := Vector2.from_angle(TAU * i / 6.0 + age * 2.0) * lerpf(24.0, 4.0, age)
		canvas.draw_rect(Rect2(spark.round(), Vector2.ONE * 2), Color(color, age))
