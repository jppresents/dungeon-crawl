extends EnemyView
## Rammbock mit Widderkopf. Senkt vor dem Ansturm die Hörner und scharrt.

const BODY := preload("res://assets/charger_body.png")
const LEG := preload("res://assets/charger_leg.png")
const HEAD_FRONT := preload("res://assets/charger_head_front.png")
const HEAD_BACK := preload("res://assets/charger_head_back.png")

const LANE := 170.0


func _draw_parts() -> void:
	for leg: Vector2 in [Vector2(-8, 1), Vector2(8, 1)]:
		draw_part(LEG, leg + step(signf(leg.x)))
	if not shows_face():
		draw_part(HEAD_BACK, _head())
	draw_part(BODY, Vector2(0, -5 + bob()) + _shiver())
	for leg: Vector2 in [Vector2(-6, 4), Vector2(6, 4)]:
		draw_part(LEG, leg + step(-signf(leg.x)))
	if shows_face():
		draw_part(HEAD_FRONT, _head())


func _head() -> Vector2:
	var low := 0.0
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: low = 3.0 * actor.attack.progress()
		AttackRunner.Phase.ACTIVE: low = 3.0
	return (Vector2(actor.facing.x * 11.0, -9 + actor.facing.y * 4.0 + low + bob()) + _shiver()).round()


func _shiver() -> Vector2:
	var winding := actor.attack.phase == AttackRunner.Phase.WINDUP
	return Vector2(roundf(sin(_age * 60.0) * actor.attack.progress()), 0) if winding else Vector2.ZERO


func draw_warning(canvas: Node2D) -> void:
	draw_lane(canvas, LANE, actor.radius)


## Staub hinter den Hufen.
func draw_strike(canvas: Node2D) -> void:
	for i in 5:
		var back := -actor.attack.direction * (8.0 + i * 7.0) \
			+ actor.attack.direction.orthogonal() * sin(_age * 40.0 + i * 2.0) * 5.0
		PixelArt.draw_disc(canvas, back + Vector2(0, 4), 5 - i, Color(Glow.DANGER_BRIGHT, 0.5 - i * 0.09))


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(_head() + Vector2(side * 2.5 - 1.5, -2), Vector2(3, 2)), eye_color())
