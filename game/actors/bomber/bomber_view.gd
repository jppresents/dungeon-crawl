extends EnemyView
## Kernsprenger: der Kern pocht immer schneller und sprengt am Ende die Schale.

const BODY_FRONT := preload("res://assets/bomber_body_front.png")
const BODY_BACK := preload("res://assets/bomber_body_back.png")
const FOOT := preload("res://assets/bomber_foot.png")

const BLAST_TIME := 0.18

var _blast_left := BLAST_TIME


func _animate(delta: float) -> void:
	super(delta)
	if (actor as Bomber).has_exploded:
		_blast_left = maxf(0.0, _blast_left - delta)


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(-5, 4) + step(-1))
	draw_part(FOOT, Vector2(5, 4) + step(1))
	draw_part(BODY_FRONT if shows_face() else BODY_BACK, _body())


func _body() -> Vector2:
	var shake := 0.0
	if actor.attack.is_running():
		shake = roundf(sin(_age * 55.0) * 1.5 * actor.attack.progress())
	return Vector2(shake, -6 + bob())


func _pulse() -> float:
	if not actor.attack.is_running():
		return 0.4 + 0.3 * sin(_age * 6.0)
	var progress := actor.attack.progress()
	return 0.5 + 0.5 * sin(progress * progress * 45.0)


func _draw_under(canvas: Node2D) -> void:
	super(canvas)
	if (actor as Bomber).has_exploded and _blast_left > 0.0:
		var share := _blast_left / BLAST_TIME
		var reach := (actor as Bomber).blast.reach
		canvas.draw_colored_polygon(circle(reach), Color(Glow.DANGER, share))
		canvas.draw_colored_polygon(circle(reach * (0.4 + 0.5 * share)), Color(Glow.DANGER_BRIGHT, share))


func draw_eyes(canvas: Node2D) -> void:
	var center := _body() if shows_face() else _body() + Vector2(0, -7)
	PixelArt.draw_disc(canvas, center, 3.0 + 2.0 * _pulse(),
		Glow.DANGER.lerp(Glow.DANGER_BRIGHT, _pulse()))
