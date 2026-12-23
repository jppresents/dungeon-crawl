extends EnemyView
## Kernsprenger: der Kern pocht immer schneller und sprengt am Ende die Schale.

const BODY_FRONT := preload("res://assets/bomber_body_front.png")
const BODY_BACK := preload("res://assets/bomber_body_back.png")
const FOOT := preload("res://assets/bomber_foot.png")


func _ready() -> void:
	super()
	enemy.died.connect(_on_died)


func _on_died() -> void:
	var bomber := enemy as Bomber
	if bomber.has_exploded:
		Effect.explosion(bomber.get_parent(), bomber.position, bomber.blast.reach, true)


## Die Explosion kommt erst, wenn er zerfällt.
func _on_attack_struck() -> void:
	pass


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


func draw_eyes(canvas: Node2D) -> void:
	var center := _body() if shows_face() else _body() + Vector2(0, -7)
	PixelArt.draw_disc(canvas, center, 3.0 + 2.0 * _pulse(),
		Glow.DANGER.lerp(Glow.DANGER_BRIGHT, _pulse()))
