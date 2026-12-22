extends EnemyView
## Laufendes Geschütz auf drei Beinen. Die Linse zeigt, wohin es zielt.

const BODY := preload("res://assets/turret_body.png")
const LENS := preload("res://assets/turret_lens.png")
const LEG := preload("res://assets/turret_leg.png")

const LINE_LENGTH := 150.0
const RECOIL := 5.0


func _draw_parts() -> void:
	draw_part(LEG, Vector2(0, 0) + step(1))
	draw_part(LEG, Vector2(-6, 2) + step(-1))
	draw_part(LEG, Vector2(6, 2) + step(-1))
	if not shows_face():
		draw_part(LENS, _lens())
	draw_part(BODY, _body())
	if shows_face():
		draw_part(LENS, _lens())


func _body() -> Vector2:
	var kick := 0.0
	if actor.attack.phase == AttackRunner.Phase.RECOVERY:
		kick = RECOIL * (1.0 - actor.attack.progress())
	return Vector2(0, -8 + bob()) - actor.facing * kick


func _lens() -> Vector2:
	return (_body() + actor.facing * Vector2(6, 5)).round()


## Dünne Linie: zielt noch mit. Breite Linie: Richtung steht fest, jetzt ausweichen.
func draw_warning(canvas: Node2D) -> void:
	var enemy := actor as RangedEnemy
	var end := enemy.attack.direction * LINE_LENGTH
	if enemy.has_locked_aim():
		canvas.draw_line(Vector2.ZERO, end, Color(Glow.DANGER, 0.6), 5.0)
		canvas.draw_line(Vector2.ZERO, end, Color(Glow.DANGER_BRIGHT, 0.7), 1.0)
	else:
		canvas.draw_line(Vector2.ZERO, end, Color(Glow.DANGER, 0.5), 1.0)


func draw_strike(_canvas: Node2D) -> void:
	pass


func draw_eyes(canvas: Node2D) -> void:
	if not shows_face():
		return
	var size := 3.0 if heat() < 0.6 else 5.0
	var corner := _lens() - Vector2.ONE * (size + 1) / 2.0
	canvas.draw_rect(Rect2(corner.round(), Vector2.ONE * size), eye_color())
