extends Node2D
## Wegwerf-Szene: prüft Touch-Eingabe und Bildrate auf echten Handys.

const SPEED := 110.0
const PLAYER_SIZE := Vector2(16, 24)

var _player := Vector2(240, 135)
var _facing := Vector2.RIGHT
var _attack_left := 0.0
var _attacks := 0

@onready var _controls: TouchControls = $TouchControls
@onready var _stats: Label = $Stats


func _ready() -> void:
	_controls.attack_pressed.connect(_on_attack)


func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	var move := _controls.get_move()
	if move:
		_facing = move.normalized()
	_player = (_player + move * SPEED * delta).clamp(PLAYER_SIZE / 2, size - PLAYER_SIZE / 2)
	_attack_left = maxf(0.0, _attack_left - delta)
	_stats.text = "%d FPS   %d Angriffe" % [Engine.get_frames_per_second(), _attacks]
	queue_redraw()


func _on_attack() -> void:
	_attacks += 1
	_attack_left = 0.15


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("2b2d42"))
	for x in range(0, int(size.x) + 1, 32):
		for y in range(0, int(size.y) + 1, 32):
			if (x + y) / 32 % 2 == 0:
				draw_rect(Rect2(x, y, 32, 32), Color("32354d"))
	draw_rect(Rect2(_player - PLAYER_SIZE / 2, PLAYER_SIZE), Color("8ecae6"))
	if _attack_left > 0.0:
		var angle := _facing.angle()
		draw_arc(_player, 26, angle - 0.9, angle + 0.9, 12, Color.WHITE, 5)
