class_name FollowCamera
extends Camera2D
## Hält den Spieler in der Bildmitte, auch am Raumrand. Bewusst ohne
## Kameragrenzen, sonst müsste man in Ecken unter den Bedienelementen kämpfen.

const FOLLOW_SPEED := 9.0
const LOOK_AHEAD := 14.0
## Die Bedienelemente liegen unten, deshalb sitzt der Spieler etwas höher.
const BASE_OFFSET := Vector2(0, 10)
const SHAKE_FADE := 28.0

var target: Actor

var _shake := 0.0


func _ready() -> void:
	if target:
		global_position = _goal()
		reset_physics_interpolation()


func shake(strength: float) -> void:
	if GameFeel.SHAKE:
		_shake = maxf(_shake, strength)


func _physics_process(delta: float) -> void:
	if target:
		global_position = global_position.lerp(_goal(), 1.0 - exp(-FOLLOW_SPEED * delta))
	_shake = move_toward(_shake, 0.0, SHAKE_FADE * delta)
	offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake


func _goal() -> Vector2:
	return target.global_position + target.facing * LOOK_AHEAD + BASE_OFFSET
