class_name RuinView
extends Node2D
## Aussehen des Testraums: Bodenplatten, Mauern, Säulen und die leuchtenden Runen,
## die bei jeder neuen Welle aufflammen.

const FLOOR := preload("res://assets/floor.png")
const DECOR := preload("res://assets/floor_decor.png")
const WALL := preload("res://assets/wall.png")
const PILLAR := preload("res://assets/pillar.png")

const TILE := 32
const FLOOR_VARIANTS := 3
const DECOR_SIZE := 24
const DECOR_VARIANTS := 6
const DECOR_COUNT := 34
const WALL_HEIGHT := 24
## So weit reicht das dunkle Mauerwerk, mehr als ein halber Bildschirm.
const OUTSIDE := 420.0
const LAYOUT_SEED := 11
const SEAL_RADIUS := 42.0
const REST_GLOW := 0.3
const FLARE_FADE := 0.8
## Leuchtende Runen in der Nordmauer.
const LAMPS: Array[float] = [80.0, 288.0, 496.0]

var _runes: Node2D
var _lights: Array[PointLight2D] = []
var _flare := 0.0
var _time := 0.0


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	z_index = Glow.GROUND_Z - 1
	var dark := CanvasModulate.new()
	dark.color = Glow.AMBIENT
	add_child(dark)
	_runes = Glow.layer(_draw_runes)
	add_child(_runes)
	for x in LAMPS:
		_add_rune_light(Vector2(x, 2))
	_add_rune_light(CombatRoom.SIZE / 2.0)
	_add_pillars.call_deferred()
	(owner as CombatRoom).wave_started.connect(func() -> void: _flare = 1.0)


func _process(delta: float) -> void:
	_time += delta
	_flare = move_toward(_flare, 0.0, FLARE_FADE * delta)
	var glow := REST_GLOW + 0.06 * sin(_time * 1.6) + 0.7 * _flare
	_runes.modulate.a = glow
	for light in _lights:
		light.energy = 0.35 + glow


func _add_rune_light(at: Vector2) -> void:
	var light := Glow.light(Glow.SMALL, Glow.RUNE, REST_GLOW)
	light.position = at
	_lights.append(light)
	add_child(light)


## Die Säulen stehen bei den Figuren, damit man davor und dahinter laufen kann.
func _add_pillars() -> void:
	var circle := PackedVector2Array()
	for i in 16:
		circle.append(Vector2.from_angle(TAU * i / 16) * (CombatRoom.PILLAR_RADIUS - 2))
	for at in CombatRoom.PILLARS:
		var pillar := Sprite2D.new()
		pillar.texture = PILLAR
		pillar.centered = false
		pillar.offset = Vector2(-17, -33)
		pillar.position = at
		pillar.light_mask = Glow.OBJECT_LAYER
		get_parent().get_node("Actors").add_child(pillar)
		var occluder := LightOccluder2D.new()
		occluder.occluder = OccluderPolygon2D.new()
		occluder.occluder.polygon = circle
		occluder.position = at
		add_child(occluder)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	var size := Vector2i(CombatRoom.SIZE)
	draw_rect(Rect2(Vector2.ZERO, CombatRoom.SIZE).grow(OUTSIDE), Color("232538"))
	for y in range(-WALL_HEIGHT * 3, size.y + WALL_HEIGHT * 2, WALL_HEIGHT):
		for x in range(-TILE * 2, size.x + TILE * 2, TILE):
			draw_texture_rect_region(WALL, Rect2(x, y, TILE, WALL_HEIGHT),
				Rect2(0, 0, TILE, WALL_HEIGHT))
	draw_rect(Rect2(Vector2(-2, -WALL_HEIGHT - 2), CombatRoom.SIZE + Vector2(4, WALL_HEIGHT + 4)),
		Color("0f101a"))
	for x in range(0, size.x, TILE):
		draw_texture_rect_region(WALL, Rect2(x, -WALL_HEIGHT, TILE, WALL_HEIGHT),
			Rect2(0, WALL_HEIGHT, TILE, WALL_HEIGHT))
		for y in range(0, size.y, TILE):
			var variant := rng.randi_range(0, FLOOR_VARIANTS - 1)
			draw_texture_rect_region(FLOOR, Rect2(x, y, TILE, TILE),
				Rect2(variant * TILE, 0, TILE, TILE))
	for i in DECOR_COUNT:
		var at := Vector2(rng.randi_range(0, size.x - DECOR_SIZE), rng.randi_range(4, size.y - DECOR_SIZE))
		var flip := -1 if rng.randf() < 0.5 else 1
		draw_texture_rect_region(DECOR, Rect2(at, Vector2.ONE * DECOR_SIZE),
			Rect2(rng.randi_range(0, DECOR_VARIANTS - 1) * DECOR_SIZE, 0, DECOR_SIZE * flip, DECOR_SIZE))
	# Schlagschatten der Nordmauer
	draw_rect(Rect2(0, 0, size.x, 5), Color(0, 0, 0.05, 0.35))


func _draw_runes(canvas: Node2D) -> void:
	var middle := CombatRoom.SIZE / 2.0
	canvas.draw_arc(middle, SEAL_RADIUS, 0, TAU, 48, Glow.RUNE, 1.0)
	canvas.draw_arc(middle, SEAL_RADIUS - 6, 0, TAU, 48, Glow.RUNE, 2.0)
	canvas.draw_arc(middle, 12, 0, TAU, 24, Glow.RUNE, 1.0)
	for i in 12:
		var out := Vector2.from_angle(TAU * i / 12)
		canvas.draw_line(middle + out * SEAL_RADIUS, middle + out * (SEAL_RADIUS + 5), Glow.RUNE, 3.0)
		if i % 3 == 0:
			canvas.draw_line(middle + out * 12, middle + out * (SEAL_RADIUS - 6), Glow.RUNE, 1.0)
	for pillar in CombatRoom.PILLARS:
		# Leitung mit Knick vom Siegel zur Säule
		var side := signf(pillar.x - middle.x)
		var start := middle + Vector2(side * (SEAL_RADIUS + 5), 0)
		var corner := Vector2(pillar.x, middle.y)
		canvas.draw_line(start, corner, Glow.RUNE, 1.0)
		canvas.draw_line(corner, pillar, Glow.RUNE, 1.0)
		canvas.draw_rect(Rect2(corner - Vector2(2, 2), Vector2(4, 4)), Glow.RUNE)
	for x in LAMPS:
		canvas.draw_arc(Vector2(x, -11), 7, 0, TAU, 20, Glow.RUNE, 1.0)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(x, -16), Vector2(x + 4, -11),
			Vector2(x, -6), Vector2(x - 4, -11)]), Glow.RUNE)
