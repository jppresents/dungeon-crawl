class_name Masonry
## Mauerwerk der Ruine, gemeinsam für Testraum und Dungeon: Boden, Mauern, Säulen.
## Mauern sind von schräg oben zu sehen: Nach Süden zeigen sie ihre Front, sonst
## nur die dunkle Krone.

const FLOOR := preload("res://assets/floor.png")
const DECOR := preload("res://assets/floor_decor.png")
const CROWN := preload("res://assets/wall_crown.png")
const FRONT := preload("res://assets/wall_front.png")

const SHAFT_WALL := preload("res://assets/shaft_wall.png")
const SHAFT_DEEP := preload("res://assets/shaft_deep.png")
const SHAFT_GLOW := preload("res://assets/shaft_glow.png")
const CRYSTAL_BASE := preload("res://assets/crystal_base.png")
const CRYSTAL_GLOW := preload("res://assets/crystal_glow.png")

const FLOOR_TILE := Vector2(32, 32)
const FLOOR_VARIANTS := 3
const WALL_TILE := Vector2(32, 24)
const DECOR_SIZE := 24
const DECOR_VARIANTS := 6
## Eine Verzierung je so viel Bodenfläche.
const DECOR_AREA := 6000.0
const RIM := Color("6b7794")
const OUTLINE := Color("0f101a")
const SHADOW := Color(0, 0, 0.05, 0.35)
const SHADOW_HEIGHT := 5.0


static func draw_floor(canvas: Node2D, area: Rect2, rng: RandomNumberGenerator,
		tint := Color.WHITE) -> void:
	tile(area, FLOOR_TILE, func(part: Rect2, cut: Rect2) -> void:
		cut.position.x += rng.randi_range(0, FLOOR_VARIANTS - 1) * FLOOR_TILE.x
		canvas.draw_texture_rect_region(FLOOR, part, cut, tint))


## Risse und Moos, frei verteilt.
static func draw_decor(canvas: Node2D, area: Rect2, rng: RandomNumberGenerator) -> void:
	for i in int(area.get_area() / DECOR_AREA):
		var at := area.position + Vector2(
			rng.randi_range(0, int(area.size.x) - DECOR_SIZE),
			rng.randi_range(4, int(area.size.y) - DECOR_SIZE))
		var flip := -1 if rng.randf() < 0.5 else 1
		canvas.draw_texture_rect_region(DECOR, Rect2(at, Vector2.ONE * DECOR_SIZE),
			Rect2(rng.randi_range(0, DECOR_VARIANTS - 1) * DECOR_SIZE, 0, DECOR_SIZE * flip, DECOR_SIZE))


## Mauerkrone. Füllt alles, was nicht begehbar ist, auch weit außerhalb.
static func draw_crown(canvas: Node2D, area: Rect2) -> void:
	canvas.draw_texture_rect(CROWN, area, true)


## Mauerfront samt Schlagschatten auf dem Boden davor.
static func draw_front(canvas: Node2D, area: Rect2) -> void:
	tile(area, WALL_TILE, func(part: Rect2, cut: Rect2) -> void:
		canvas.draw_texture_rect_region(FRONT, part, cut))
	draw_foot_shadow(canvas, area)


## Ruft [param draw] für jede Kachel auf, am Rand zugeschnitten.
static func tile(area: Rect2, tile: Vector2, draw: Callable) -> void:
	var y := area.position.y
	while y < area.end.y:
		var x := area.position.x
		while x < area.end.x:
			var part := Rect2(Vector2(x, y), tile).intersection(area)
			if part.has_area():
				draw.call(part, Rect2(part.position - Vector2(x, y), part.size))
			x += tile.x
		y += tile.y


## Säule für die Ebene der Figuren, damit man davor und dahinter laufen kann.
static func pillar(at: Vector2, radius: float) -> Sprite2D:
	var result := Sprite2D.new()
	result.texture = load("res://assets/pillar_%d.png" % int(radius))
	result.centered = false
	# Die Standfläche ist der untere Kreis des Bildes.
	result.offset = -Vector2(radius + 2, 2 * radius + 3)
	result.position = at
	result.light_mask = Glow.OBJECT_LAYER
	return result


## Schlagschatten südlich von einem Hindernis.
static func draw_foot_shadow(canvas: Node2D, box: Rect2) -> void:
	canvas.draw_rect(Rect2(box.position.x, box.end.y, box.size.x, SHADOW_HEIGHT), SHADOW)


## Schacht im Boden. Oben ist seine Mauer zu sehen, darunter verliert er sich im Dunkel.
static func draw_shaft(canvas: Node2D, box: Rect2) -> void:
	canvas.draw_rect(box, RIM)
	canvas.draw_rect(box.grow(-2), OUTLINE)
	var hole := box.grow(-3)
	tile(hole, SHAFT_DEEP.get_size(), func(part: Rect2, cut: Rect2) -> void:
		canvas.draw_texture_rect_region(SHAFT_DEEP, part, cut))
	tile(Rect2(hole.position, Vector2(hole.size.x, SHAFT_WALL.get_height())), SHAFT_WALL.get_size(),
		func(part: Rect2, cut: Rect2) -> void:
			canvas.draw_texture_rect_region(SHAFT_WALL, part, cut))


## Glühende Leitungen tief im Schacht, unterhalb der Mauer.
static func draw_shaft_glow(canvas: Node2D, box: Rect2) -> void:
	var hole := box.grow(-3)
	tile(hole, SHAFT_GLOW.get_size(), func(part: Rect2, cut: Rect2) -> void:
		var hidden := maxf(0.0, hole.position.y + SHAFT_WALL.get_height() - part.position.y)
		if hidden < part.size.y:
			var down := Vector2(0, hidden)
			canvas.draw_texture_rect_region(SHAFT_GLOW, Rect2(part.position + down, part.size - down),
				Rect2(cut.position + down, cut.size - down), Glow.RUNE))


## Leuchtender Kristall für die Ebene der Figuren.
static func crystal(at: Vector2) -> Node2D:
	var result := Node2D.new()
	result.position = at
	result.light_mask = Glow.OBJECT_LAYER
	# Die Standfläche liegt unten im Bild.
	var corner := -Vector2(CRYSTAL_BASE.get_width() / 2.0, CRYSTAL_BASE.get_height() - 8.0)
	result.draw.connect(func() -> void: result.draw_texture(CRYSTAL_BASE, corner))
	result.add_child(Glow.layer(func(canvas: Node2D) -> void:
		canvas.draw_texture(CRYSTAL_GLOW, corner, Glow.RUNE)))
	var light := Glow.light(Glow.SMALL, Glow.RUNE, 0.8)
	light.position = Vector2(0, -6)
	result.add_child(light)
	return result


static func pillar_shadow(at: Vector2, radius: float) -> LightOccluder2D:
	var circle := PackedVector2Array()
	for i in 16:
		circle.append(at + Vector2.from_angle(TAU * i / 16) * (radius - 2))
	return light_blocker(circle, true)


## Lässt kein Licht durch: eine Linie oder eine geschlossene Form.
static func light_blocker(points: PackedVector2Array, closed := false) -> LightOccluder2D:
	var result := LightOccluder2D.new()
	result.occluder = OccluderPolygon2D.new()
	result.occluder.closed = closed
	result.occluder.polygon = points
	return result
