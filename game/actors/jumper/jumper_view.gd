extends EnemyView
## Springer: eine Kuppel auf einer Spirale, die sich staucht und streckt.

const HEAD_FRONT := preload("res://assets/jumper_head_front.png")
const HEAD_BACK := preload("res://assets/jumper_head_back.png")
const COIL := preload("res://assets/jumper_coil.png")
const FOOT := preload("res://assets/jumper_foot.png")

const COILS := 3
const JUMP_HEIGHT := 52.0


## Sein Horn sitzt mitten auf der Kuppel.
func spike_room() -> float:
	return super() + 4.0 if enemy.damage_tier else 0.0


func _jumper() -> Jumper:
	return actor as Jumper


func _draw_parts() -> void:
	var lift := _lift()
	var gap := _gap()
	draw_part(FOOT, Vector2(0, 4 + lift))
	for i in COILS:
		draw_part(COIL, Vector2(0, 1 + lift - i * gap))
	draw_part(HEAD_FRONT if shows_face() else HEAD_BACK, _head())


func _head() -> Vector2:
	return Vector2(roundf(actor.facing.x), roundf(-3 + _lift() - COILS * _gap()))


func _lift() -> float:
	var flight := _jumper().flight()
	return -roundf(4.0 * flight * (1.0 - flight) * JUMP_HEIGHT) + bob() * 2.0


## Abstand der Windungen: gestaucht vor dem Sprung, gestreckt in der Luft.
func _gap() -> float:
	var attack := actor.attack
	match attack.phase:
		AttackRunner.Phase.WINDUP:
			return 6.0 if _jumper().is_airborne() \
				else lerpf(4.0, 1.0, attack.progress() / _jumper().takeoff)
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return 1.0 + 3.0 * attack.progress() + sin(_age * 25.0) * 0.8
	return 4.0


func draw_warning(canvas: Node2D) -> void:
	draw_landing(canvas, _jumper().landing - actor.global_position, _jumper().flight(),
		_jumper().is_airborne())


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-3.0, 3.0]:
			canvas.draw_rect(Rect2(_head() + Vector2(side - 1, 0), Vector2(3, 3)), eye_color())
