extends EnemyView
## Spalter: zwei Hälften einer Geode. Der Riss wird mit jedem Treffer breiter.

const LEFT := preload("res://assets/splitter_left.png")
const RIGHT := preload("res://assets/splitter_right.png")
const FOOT := preload("res://assets/splitter_foot.png")


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(-6, 4) + step(-1))
	draw_part(FOOT, Vector2(6, 4) + step(1))
	var gap := _gap()
	draw_part(LEFT, _body() - Vector2(5 + gap, 0))
	draw_part(RIGHT, _body() + Vector2(5 + gap, 0))


func _body() -> Vector2:
	return Vector2(0, roundf(-8 + bob() - 4.0 * _rear())) + (actor.facing * 7.0 * _slam()).round()


## Bäumt sich vor dem Schlag auf und wirft sich dann nach vorn.
func _rear() -> float:
	return actor.attack.progress() if actor.attack.phase == AttackRunner.Phase.WINDUP else 0.0


func _slam() -> float:
	match actor.attack.phase:
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return 1.0 - actor.attack.progress()
	return 0.0


func _gap() -> float:
	return roundf(3.0 * (1.0 - float(actor.health) / actor.max_health)) + roundf(2.0 * _rear())


func draw_eyes(canvas: Node2D) -> void:
	var at := _body()
	for i in 6:
		var bend: float = [0, 1, 0, -1, 0, 1][i]
		canvas.draw_rect(Rect2(at + Vector2(bend - 1, -9 + i * 3), Vector2(2 + _gap(), 3)), eye_color())
	if shows_face():
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(at + Vector2(side * (6 + _gap()) - 1, -2), Vector2(2, 2)), eye_color())
