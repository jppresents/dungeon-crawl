extends EnemyView
## Mörser: dickbauchiger Topf. Die Glut in der Mündung steigt vor dem Wurf.

const BODY := preload("res://assets/mortar_body.png")
const FOOT := preload("res://assets/mortar_foot.png")


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(-8, 3) + step(-1))
	draw_part(FOOT, Vector2(8, 3) + step(1))
	draw_part(BODY, _body())
	draw_part(FOOT, Vector2(0, 5) + step(-1))


func _body() -> Vector2:
	var press := 0.0
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: press = -2.0 * actor.attack.progress()
		AttackRunner.Phase.RECOVERY: press = 4.0 * (1.0 - actor.attack.progress())
	return Vector2(0, roundf(-6 + bob() + press))


## Der Einschlag wird vom Geschoss angezeigt.
func draw_warning(_canvas: Node2D) -> void:
	pass


func draw_strike(_canvas: Node2D) -> void:
	pass


func draw_eyes(canvas: Node2D) -> void:
	var glow := roundf(lerpf(3.0, 9.0, heat()))
	canvas.draw_rect(Rect2((_body() + Vector2(-glow / 2.0, -9)).round(), Vector2(glow, 2)), eye_color())
	if actor.attack.phase == AttackRunner.Phase.WINDUP:
		for i in 3:
			var rise := fposmod(_age * 2.0 + i / 3.0, 1.0)
			canvas.draw_rect(Rect2((_body() + Vector2(sin(i * 2.4) * 5.0, -11 - rise * 12.0)).round(),
				Vector2(2, 2)), Color(Glow.DANGER_BRIGHT, 1.0 - rise))
