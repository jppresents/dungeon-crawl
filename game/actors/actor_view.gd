class_name ActorView
extends Node2D
## Platzhalterdarstellung aus einfachen Formen. Liest den Actor nur aus und
## kann später durch Sprites ersetzt werden, ohne Spiellogik anzufassen.

const FLASH_TIME := 0.09

@export var color := Color.WHITE
@export var body_size := Vector2(14, 20)

var _flash_left := 0.0

@onready var actor: Actor = get_parent()


func _ready() -> void:
	actor.hurt.connect(func() -> void: _flash_left = FLASH_TIME)


func _process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	queue_redraw()


func body_color() -> Color:
	return Color.WHITE if _flash_left > 0.0 and GameFeel.FLASH else color


## Der Fußpunkt liegt im Zentrum der Trefferfläche.
func draw_body(tint: Color, squash := 1.0) -> void:
	var size := Vector2(body_size.x / squash, body_size.y * squash)
	draw_circle(Vector2(0, 3), actor.radius, Color(0, 0, 0, 0.3 * tint.a))
	draw_rect(Rect2(Vector2(-size.x / 2, 6 - size.y), size), tint)
	var eyes := Vector2(0, 6 - size.y * 0.7) + actor.facing * Vector2(4, 3)
	draw_rect(Rect2(eyes - Vector2(3, 1.5), Vector2(2, 3)), Color(0.1, 0.1, 0.15, tint.a))
	draw_rect(Rect2(eyes - Vector2(-1, 1.5), Vector2(2, 3)), Color(0.1, 0.1, 0.15, tint.a))


func draw_sector(reach: float, tint: Color) -> void:
	var half := deg_to_rad(actor.attack.data.arc_degrees) / 2.0
	var middle := actor.attack.direction.angle()
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		points.append(Vector2.from_angle(middle + lerpf(-half, half, i / 12.0)) * reach)
	draw_colored_polygon(points, tint)
