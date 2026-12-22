class_name ActorView
extends Node2D
## Setzt eine Figur aus starren Steinteilen zusammen. Liest den Actor nur aus und
## kann ersetzt werden, ohne Spiellogik anzufassen.
##
## Drei Ebenen: [method _draw_under] leuchtet auf dem Boden, [method _draw_parts]
## liegt im Licht der Szene, [method _draw_over] leuchtet über der Figur.

const FLASH_TIME := 0.09
## Unterkante der Figur unter dem Zentrum der Trefferfläche.
const GROUND := 6.0
const STRIDE := 0.13

## Größe gegenüber einer normalen Figur. Die Sprites müssen dazu passen.
@export var size := 1.0

## 0: zusammengesetzt, 1: Teile weit verstreut.
var scatter := 0.0

var _flash_left := 0.0
var _walk := 0.0
var _part := 0
var _under: Node2D
var _over: Node2D

@onready var actor: Actor = get_parent()


func _ready() -> void:
	light_mask = Glow.OBJECT_LAYER
	_under = Glow.layer(_draw_under, true)
	_over = Glow.layer(_draw_over)
	add_child(_under)
	add_child(_over)
	actor.hurt.connect(func() -> void: _flash_left = FLASH_TIME)


func _process(delta: float) -> void:
	_flash_left = maxf(0.0, _flash_left - delta)
	var pace := actor.velocity.length()
	_walk = _walk + pace * STRIDE * delta if pace > 5.0 else 0.0
	_animate(delta)
	queue_redraw()
	_under.queue_redraw()
	_over.queue_redraw()


func _draw() -> void:
	_part = 0
	_draw_parts()


func _animate(_delta: float) -> void:
	pass


func _draw_parts() -> void:
	pass


func _draw_under(_canvas: Node2D) -> void:
	pass


func _draw_over(_canvas: Node2D) -> void:
	pass


func shows_face() -> bool:
	return actor.facing.y > -0.6


## Auf und ab beim Laufen, ganze Pixel.
func bob() -> float:
	return -roundf(absf(sin(_walk)) * 1.4)


## Hebt abwechselnd den linken (-1) und rechten (1) Fuß.
func step(side: float) -> Vector2:
	return Vector2(0, -roundf(maxf(0.0, sin(_walk) * side) * 3.0))


## Punkt neben der Figur, von schräg oben gesehen.
func beside(side: float, distance: float) -> Vector2:
	var offset := actor.facing.rotated(PI / 2.0) * side * distance
	return Vector2(offset.x, offset.y * 0.5)


func draw_part(texture: Texture2D, center: Vector2, tint := Color.WHITE) -> void:
	# Goldener Winkel: verteilt beliebig viele Teile gleichmäßig.
	center += Vector2.from_angle(_part * 2.4 + 0.6) * Vector2(26, 16) * size * scatter
	center.y += (GROUND * size - center.y) * scatter * 0.6
	_part += 1
	if _flash_left > 0.0 and GameFeel.FLASH:
		tint = Color(12, 12, 12, tint.a)
	_draw_sprite(texture, (center - texture.get_size() / 2.0).round(), tint)


## Zeichnet ein Teil an seinen endgültigen Platz, [param corner] ist oben links.
func _draw_sprite(texture: Texture2D, corner: Vector2, tint: Color) -> void:
	draw_texture(texture, corner, tint)


func draw_shadow(canvas: Node2D, width: float) -> void:
	PixelArt.draw_shadow(canvas, Vector2(0, GROUND * size), width * size * (1.0 - scatter * 0.5))


## Kreisende Sterne über einer benommenen Figur, in der Höhe [param top].
func draw_stars(canvas: Node2D, top: float, time: float) -> void:
	for i in 3:
		var around := Vector2.from_angle(time * 5.0 + i * TAU / 3.0) * Vector2(10, 3)
		canvas.draw_rect(Rect2((around + Vector2(-1, top)).round(), Vector2(2, 2)), Glow.GOLD_BRIGHT)


## Fläche des laufenden Angriffs. Der erste Punkt schließt den Umriss.
func sector(reach: float) -> PackedVector2Array:
	if actor.attack.data.arc_degrees >= 360.0:
		return circle(reach)
	var half := deg_to_rad(actor.attack.data.arc_degrees) / 2.0
	var middle := actor.attack.direction.angle()
	var points := PackedVector2Array([Vector2.ZERO])
	for i in 13:
		points.append(Vector2.from_angle(middle + lerpf(-half, half, i / 12.0)) * reach)
	return points


static func circle(reach: float, center := Vector2.ZERO) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 28:
		points.append(center + Vector2.from_angle(TAU * i / 28.0) * reach)
	return points
