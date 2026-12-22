extends EnemyView
## Schläfer: grauer Wasserspeier. Beim Erwachen glühen die Augen und die Flügel
## klappen auf.

const BODY := preload("res://assets/sleeper_body.png")
const HEAD_FRONT := preload("res://assets/sleeper_head_front.png")
const HEAD_BACK := preload("res://assets/sleeper_head_back.png")
const WING_LEFT := preload("res://assets/sleeper_wing_left.png")
const WING_RIGHT := preload("res://assets/sleeper_wing_right.png")

const STONE := Color(0.62, 0.66, 0.74)


func _draw_parts() -> void:
	var tint := STONE if _is_stone() else Color.WHITE
	var open := _open()
	var wing := Vector2(6.0 + 10.0 * open, -7.0 - 6.0 * open)
	if shows_face():
		_draw_wings(wing, tint)
	draw_part(BODY, Vector2(0, -2), tint)
	if not shows_face():
		_draw_wings(wing, tint)
	draw_part(HEAD_FRONT if shows_face() else HEAD_BACK, _head(), tint)


func _draw_wings(wing: Vector2, tint: Color) -> void:
	draw_part(WING_LEFT, wing * Vector2(-1, 1), tint)
	draw_part(WING_RIGHT, wing, tint)


func _is_stone() -> bool:
	return (actor as Sleeper).is_stone()


func _open() -> float:
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: return ease(actor.attack.progress(), 0.3)
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return 1.0 - ease(actor.attack.progress(), 3.0)
	return 0.0


func _head() -> Vector2:
	var lunge := actor.facing * 4.0 if actor.attack.phase == AttackRunner.Phase.ACTIVE else Vector2.ZERO
	return (Vector2(actor.facing.x * 2.0, -12.0 - 3.0 * _open()) + lunge).round()


func heat() -> float:
	return 0.0 if _is_stone() else super()


func draw_eyes(canvas: Node2D) -> void:
	if shows_face() and not _is_stone():
		canvas.draw_rect(Rect2(_head() + Vector2(-3, 0), Vector2(6, 2)), eye_color())
