class_name DamageNumber
extends Node2D
## Schaden eines Treffers als Zahl. Steigt auf, verblasst und verschwindet von selbst.

const LIFETIME := 0.9
const RISE := 22.0
## Anfang über dem Fuß der Figur, über ihrem Kopf.
const HEIGHT := 28.0
## Schnelle Treffer stehen abwechselnd links und rechts, damit man jede Zahl lesen kann.
const SPREAD := 9.0
const INK := Color("14131f")

static var _side := 1.0

var _text := ""
var _age := 0.0
var _layer: Node2D


func _init(damage: int) -> void:
	_text = str(damage)
	_side = -_side
	_layer = Glow.layer(_draw_number)
	_layer.position.x = SPREAD * _side
	add_child(_layer)


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	var share := _age / LIFETIME
	_layer.position.y = roundf(-HEIGHT - RISE * (1.0 - (1.0 - share) * (1.0 - share)))
	_layer.modulate.a = minf(1.0, (1.0 - share) * 3.0)


func _draw_number(canvas: Node2D) -> void:
	for offset: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		Fonts.draw_centered(canvas, Fonts.SMALL, offset, _text, INK)
	Fonts.draw_centered(canvas, Fonts.SMALL, Vector2.ZERO, _text, Glow.GOLD_BRIGHT)
