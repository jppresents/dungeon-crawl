extends EnemyView
## Stampfer: hebt ein Bein, kippt zur Seite und lässt es fallen.

const BODY := preload("res://assets/stomper_body.png")
const LEG := preload("res://assets/stomper_leg.png")
const HEAD_FRONT := preload("res://assets/stomper_head_front.png")
const HEAD_BACK := preload("res://assets/stomper_head_back.png")


func _draw_parts() -> void:
	var lift := _lift()
	draw_part(LEG, Vector2(-8, -2) + step(-1) * 1.4)
	draw_part(LEG, Vector2(8, -2 - 11.0 * lift) + step(1) * 1.4)
	if not shows_face():
		draw_part(HEAD_BACK, _head())
	draw_part(BODY, _body())
	if shows_face():
		draw_part(HEAD_FRONT, _head())


func _lift() -> float:
	return ease(actor.attack.progress(), 0.4) if actor.attack.phase == AttackRunner.Phase.WINDUP else 0.0


func _body() -> Vector2:
	return Vector2(roundf(-3.0 * _lift()), roundf(-14 + bob() - 2.0 * _lift()))


func _head() -> Vector2:
	return _body() + Vector2(roundf(actor.facing.x * 5.0), -7 if not shows_face() else -5)


## So weit läuft die Welle.
func draw_warning(canvas: Node2D) -> void:
	var progress := actor.attack.progress()
	var area := circle(actor.attack.data.reach)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.05 + 0.07 * progress))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.5), 1.0)
	canvas.draw_colored_polygon(circle(4.0 + 14.0 * progress), Color(Glow.DANGER, 0.5))


func draw_strike(canvas: Node2D) -> void:
	canvas.draw_colored_polygon(circle(18.0), Color(Glow.DANGER_BRIGHT, 0.9))


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		canvas.draw_rect(Rect2((_head() + Vector2(-3, 0)).round(), Vector2(6, 2)), eye_color())
