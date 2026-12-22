extends EnemyView
## Splitterling: eine Scherbe mit zwei Augen, die beim Biss vorspringt.

const BODY := preload("res://assets/mite_body.png")
const FOOT := preload("res://assets/burrower_clod.png")


func _draw_parts() -> void:
	draw_part(BODY, _body())


func _body() -> Vector2:
	var reach := 0.0
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: reach = -3.0 * actor.attack.progress()
		AttackRunner.Phase.ACTIVE: reach = 7.0
	return (Vector2(0, 1 + bob() * 2.0) + actor.facing * reach).round()


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(_body() + Vector2(side * 2.0, 0), Vector2(1, 2)), eye_color())
