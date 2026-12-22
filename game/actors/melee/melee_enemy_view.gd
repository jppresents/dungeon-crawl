extends EnemyView
## Steinwächter mit großen Fäusten, die er zum Schlag über den Kopf hebt.

const HEAD_FRONT := preload("res://assets/guardian_head_front.png")
const HEAD_BACK := preload("res://assets/guardian_head_back.png")
const BODY := preload("res://assets/guardian_body.png")
const FIST := preload("res://assets/guardian_fist.png")
const FOOT := preload("res://assets/guardian_foot.png")


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(-5, 4) + step(-1))
	draw_part(FOOT, Vector2(5, 4) + step(1))
	var fists: Array[Vector2] = [_fist(-1), _fist(1)]
	var raised := actor.attack.phase == AttackRunner.Phase.WINDUP
	for fist in fists:
		if fist.y < 0 and not raised:
			draw_part(FIST, fist)
	if not shows_face():
		draw_part(HEAD_BACK, _head())
	draw_part(BODY, Vector2(0, -4 + bob()))
	if shows_face():
		draw_part(HEAD_FRONT, _head())
	for fist in fists:
		if fist.y >= 0 or raised:
			draw_part(FIST, fist)


func _head() -> Vector2:
	return Vector2(roundf(actor.facing.x * 2.0), -12 + bob())


func _fist(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 12.0) + Vector2(0, bob())
	var raised := Vector2(side * 8.0, -19)
	var down := attack.direction * (attack.data.reach - 12.0 if attack.data else 0.0) \
		+ attack.direction.rotated(PI / 2.0) * side * 6.0
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(raised, ease(attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return raised.lerp(down, minf(1.0, attack.progress() * 2.0))
		AttackRunner.Phase.RECOVERY: return down.lerp(rest, ease(attack.progress(), 2.0))
	return rest


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		var slit := _head() + Vector2(-3 + roundf(actor.facing.x), 0)
		canvas.draw_rect(Rect2(slit.round(), Vector2(6, 2)), eye_color())
