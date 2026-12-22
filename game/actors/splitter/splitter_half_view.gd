extends EnemyView
## Eine Hälfte des Spalters, hüpft auf einem Fuß.

const LEFT := preload("res://assets/splitter_left.png")
const RIGHT := preload("res://assets/splitter_right.png")
const FOOT := preload("res://assets/splitter_foot.png")


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(0, 4 + bob()))
	draw_part(LEFT if _side() < 0 else RIGHT, _body())


func _side() -> float:
	return (actor as SplitterHalf).side


func _body() -> Vector2:
	var reach := 6.0 if actor.attack.phase == AttackRunner.Phase.ACTIVE else 0.0
	return (Vector2(0, -7 + bob() * 2.0) + actor.facing * reach).round()


func draw_eyes(canvas: Node2D) -> void:
	canvas.draw_rect(Rect2(_body() + Vector2(-_side() * 5.0 - 1, -7), Vector2(2, 13)), eye_color())
	if shows_face():
		canvas.draw_rect(Rect2(_body() + Vector2(_side() - 1, -2), Vector2(2, 2)), eye_color())
