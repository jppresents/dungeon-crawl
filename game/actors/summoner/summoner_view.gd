extends EnemyView
## Beschwörer: Kapuzengestalt aus Steinplatten, um die zwei Steine schweben.

const ROBE := preload("res://assets/summoner_robe.png")
const HOOD_FRONT := preload("res://assets/summoner_hood_front.png")
const HOOD_BACK := preload("res://assets/summoner_hood_back.png")
const STONE := preload("res://assets/summoner_stone.png")


func _draw_parts() -> void:
	draw_part(ROBE, Vector2(0, -2 + bob()))
	draw_part(HOOD_FRONT if shows_face() else HOOD_BACK, _hood())
	for side: float in [-1.0, 1.0]:
		draw_part(STONE, _stone(side))


func _hood() -> Vector2:
	return Vector2(roundf(actor.facing.x), roundf(-13 + bob() - 2.0 * _call()))


## Wie weit die Beschwörung ist.
func _call() -> float:
	return actor.attack.progress() if actor.attack.phase == AttackRunner.Phase.WINDUP else 0.0


func _stone(side: float) -> Vector2:
	var sway := sin(_age * 3.0 + side) * 1.5
	return Vector2(side * (13.0 - 4.0 * _call()), roundf(-7 + sway - 16.0 * ease(_call(), 0.4)))


## Hier erscheint gleich ein Splitterling.
func draw_warning(canvas: Node2D) -> void:
	var center := (actor as Summoner).summon_offset()
	var ring := circle(11.0 - 3.0 * _call(), center)
	canvas.draw_colored_polygon(ring, Color(Glow.DANGER, 0.1 + 0.35 * _call()))
	ring.append(ring[0])
	canvas.draw_polyline(ring, Color(Glow.DANGER, 0.9), 1.0)
	for i in 3:
		var from := center + Vector2.from_angle(_age * 4.0 + i * TAU / 3.0) * 11.0
		var to := center + Vector2.from_angle(_age * 4.0 + (i + 1) * TAU / 3.0) * 11.0
		canvas.draw_line(from, to, Color(Glow.DANGER, 0.7), 1.0)


func draw_strike(_canvas: Node2D) -> void:
	pass


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(_hood() + Vector2(side * 2.0 - 1, 1), Vector2(2, 2)), eye_color())
	if _call() > 0.0:
		for side: float in [-1.0, 1.0]:
			canvas.draw_rect(Rect2(_stone(side) - Vector2.ONE, Vector2(3, 3)), eye_color())
