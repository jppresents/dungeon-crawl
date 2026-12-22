class_name Runes
extends Node2D
## Leuchtende Zeichen der Ruine: Siegel in der Raummitte, Leitungen zu den Säulen
## und Lampen in der Nordmauer. Der Ursprung ist die Raummitte.

const CONDUIT_GAP := 5.0
const REST_GLOW := 0.3
const AWAKE_GLOW := 0.6
const FLARE_FADE := 0.8
const LAMP_HEIGHT := 11.0

## 0: kein Siegel, nur Lampen.
var seal_radius := 42.0
var pillars := PackedVector2Array()
## Punkte auf der Unterkante der Nordmauer.
var lamps := PackedVector2Array()
## Leuchtet dauerhaft heller, zum Beispiel wenn der Raum befreit ist.
var awake := false

var _lights: Array[PointLight2D] = []
var _signs: Node2D
var _flare := 0.0
var _time := 0.0


func _ready() -> void:
	_signs = Glow.layer(_draw_signs)
	add_child(_signs)
	for lamp in lamps:
		_add_light(lamp + Vector2(0, 2))
	if seal_radius > 0.0:
		_add_light(Vector2.ZERO)


## Flammt kurz auf, etwa bei einer neuen Welle.
func flare() -> void:
	_flare = 1.0


func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, FLARE_FADE * delta)
	var rest := AWAKE_GLOW if awake else REST_GLOW
	var glow := rest + 0.06 * sin(_time * 1.6) + (1.0 - rest) * _flare
	_signs.modulate.a = glow
	for light in _lights:
		light.energy = 0.35 + glow


func _add_light(at: Vector2) -> void:
	var light := Glow.light(Glow.SMALL, Glow.RUNE, REST_GLOW)
	light.position = at
	_lights.append(light)
	add_child(light)


func _draw_signs(canvas: Node2D) -> void:
	if seal_radius > 0.0:
		_draw_seal(canvas)
	for lamp in lamps:
		var at := lamp - Vector2(0, LAMP_HEIGHT)
		canvas.draw_arc(at, 7, 0, TAU, 20, Glow.RUNE, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -5),
			at + Vector2(4, 0), at + Vector2(0, 5), at + Vector2(-4, 0)]), Glow.RUNE)


func _draw_seal(canvas: Node2D) -> void:
	canvas.draw_arc(Vector2.ZERO, seal_radius, 0, TAU, 48, Glow.RUNE, 1.0)
	canvas.draw_arc(Vector2.ZERO, seal_radius - 6, 0, TAU, 48, Glow.RUNE, 2.0)
	canvas.draw_arc(Vector2.ZERO, 12, 0, TAU, 24, Glow.RUNE, 1.0)
	for i in 12:
		var out := Vector2.from_angle(TAU * i / 12)
		canvas.draw_line(out * seal_radius, out * (seal_radius + CONDUIT_GAP), Glow.RUNE, 3.0)
		if i % 3 == 0:
			canvas.draw_line(out * 12, out * (seal_radius - 6), Glow.RUNE, 1.0)
	for pillar in pillars:
		# Leitung mit Knick vom Siegel zur Säule
		var start := Vector2(signf(pillar.x) * (seal_radius + CONDUIT_GAP), 0)
		var corner := Vector2(pillar.x, 0)
		if absf(corner.x) <= absf(start.x):
			continue
		canvas.draw_line(start, corner, Glow.RUNE, 1.0)
		canvas.draw_line(corner, pillar, Glow.RUNE, 1.0)
		canvas.draw_rect(Rect2(corner - Vector2(2, 2), Vector2(4, 4)), Glow.RUNE)
