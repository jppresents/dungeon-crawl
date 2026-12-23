extends ActorView
## Puppe aus Säcken und Holz auf einem Steinfuß. Schwankt nach einem Treffer.

const FOOT := preload("res://assets/dummy_foot.png")
const POST := preload("res://assets/dummy_post.png")
const ARMS := preload("res://assets/dummy_arms.png")
const BODY := preload("res://assets/dummy_body.png")
const HEAD := preload("res://assets/dummy_head.png")
const SWAY := 5.0
const SWAY_SPEED := 22.0
const SWAY_FADE := 6.0

var _age := INF
## Seite, zu der sie zuerst kippt.
var _side := 1.0


func _ready() -> void:
	super()
	actor.hurt.connect(func() -> void:
		_age = 0.0
		_side = -1.0 if actor.knockback.x < 0.0 else 1.0)


func _animate(delta: float) -> void:
	_age += delta


func _draw_parts() -> void:
	draw_part(FOOT, Vector2(0, 5))
	draw_part(POST, Vector2(0, -2))
	draw_part(ARMS, _swayed(Vector2(0, -12)))
	draw_part(BODY, _swayed(Vector2(0, -8)))
	draw_part(HEAD, _swayed(Vector2(0, -20)))


## Je höher ein Teil sitzt, desto weiter schwankt es.
func _swayed(at: Vector2) -> Vector2:
	var sway := sin(_age * SWAY_SPEED) * exp(-_age * SWAY_FADE) if _age < 2.0 else 0.0
	return at + Vector2(roundf(_side * sway * SWAY * -at.y / 20.0), 0)


func _draw_under(canvas: Node2D) -> void:
	draw_shadow(canvas, 10)
