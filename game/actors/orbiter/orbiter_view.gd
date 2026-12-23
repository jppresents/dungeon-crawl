extends EnemyView
## Umkreiser: schwebende Maske. Die kreisenden Klingen zeigen beim Stoß nach vorn.

const MASK_FRONT := preload("res://assets/orbiter_mask_front.png")
const MASK_BACK := preload("res://assets/orbiter_mask_back.png")
const BLADE := preload("res://assets/orbiter_blade.png")

const LANE := 88.0


func _draw_parts() -> void:
	var blades: Array[Vector2] = [_blade(0.0), _blade(PI)]
	for blade in blades:
		if blade.y < _mask().y:
			draw_part(BLADE, blade)
	draw_part(MASK_FRONT if shows_face() else MASK_BACK, _mask())
	for blade in blades:
		if blade.y >= _mask().y:
			draw_part(BLADE, blade)


func _mask() -> Vector2:
	return Vector2(roundf(actor.facing.x * 2.0), roundf(-9 + sin(_age * 4.0) * 2.0))


func _blade(offset: float) -> Vector2:
	var angle := _age * 5.0 + offset
	var around := _mask() + Vector2(cos(angle) * 13.0, sin(angle) * 5.0)
	var aimed := _mask() + actor.facing * 12.0 \
		+ actor.facing.orthogonal() * (4.0 if offset else -4.0)
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: return around.lerp(aimed, ease(actor.attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return aimed
		AttackRunner.Phase.RECOVERY: return aimed.lerp(around, actor.attack.progress())
	return around


func draw_warning(canvas: Node2D) -> void:
	draw_lane(canvas, LANE, actor.radius)


## Schwebt und wirbelt nichts auf.
func _on_attack_struck() -> void:
	pass


func draw_strike(canvas: Node2D) -> void:
	canvas.draw_line(Vector2.ZERO, -actor.attack.direction * 30.0, Color(Glow.DANGER_BRIGHT, 0.6), 4.0)


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(_mask() + Vector2(side * 2.5 - 1.5, -2), Vector2(3, 2)), eye_color())
