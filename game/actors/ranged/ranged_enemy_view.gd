extends EnemyView

const LINE_LENGTH := 150.0


## Dünne Linie: zielt noch mit. Breite Linie: Richtung steht fest, jetzt ausweichen.
func draw_warning() -> void:
	var enemy := actor as RangedEnemy
	var end := enemy.attack.direction * LINE_LENGTH
	if enemy.has_locked_aim():
		draw_line(Vector2.ZERO, end, Color(WARNING, 0.55), 5.0)
	else:
		draw_line(Vector2.ZERO, end, Color(WARNING, 0.35), 1.5)
	draw_circle(enemy.attack.direction * 11.0, 1.0 + 4.0 * enemy.attack.progress(), Color(1, 0.8, 0.4))


func draw_strike() -> void:
	pass
