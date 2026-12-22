extends EnemyView
## Wühler: unten nur ein wandernder Erdhügel, oben ein Bohrkegel mit Schaufeln.

const BODY_FRONT := preload("res://assets/burrower_body_front.png")
const BODY_BACK := preload("res://assets/burrower_body_back.png")
const CLAW_LEFT := preload("res://assets/burrower_claw_left.png")
const CLAW_RIGHT := preload("res://assets/burrower_claw_right.png")
const MOUND := preload("res://assets/burrower_mound.png")
const CLOD := preload("res://assets/burrower_clod.png")

const TRAIL := 6
const TRAIL_STEP := 11.0

## Aufgeworfene Erde hinter dem Hügel, in Weltkoordinaten.
var _trail: Array[Vector2] = []


func _animate(delta: float) -> void:
	super(delta)
	if actor.is_hidden() and (_trail.is_empty() \
			or _trail.back().distance_to(actor.global_position) > TRAIL_STEP):
		_trail.append(actor.global_position)
	if _trail.size() > TRAIL or not actor.is_hidden() and _trail:
		_trail.pop_front()


func _draw_parts() -> void:
	if actor.is_hidden():
		for at in _trail:
			draw_part(CLOD, at - actor.global_position + Vector2(0, 4))
		var digging := actor.attack.is_running()
		var shake := roundf(sin(_age * (50.0 if digging else 18.0)))
		draw_part(MOUND, Vector2(shake, 2))
		return
	var rise := _rise()
	draw_part(BODY_FRONT if shows_face() else BODY_BACK, _body())
	var spread := 10.0 + 3.0 * rise
	draw_part(CLAW_LEFT, Vector2(-spread, -1 - 8.0 * rise))
	draw_part(CLAW_RIGHT, Vector2(spread, -1 - 8.0 * rise))
	draw_part(MOUND, Vector2(0, 5))


## Schießt beim Auftauchen hoch und sackt dann zusammen.
func _rise() -> float:
	match actor.attack.phase:
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return 1.0 - ease(actor.attack.progress(), 0.4)
	return 0.0


func _body() -> Vector2:
	return Vector2(roundf(actor.facing.x + sin(_age * 9.0)), roundf(-5 - 8.0 * _rise()))


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		for side: float in [-3.0, 3.0]:
			canvas.draw_rect(Rect2(_body() + Vector2(side - 1, 4), Vector2(3, 2)), eye_color())
