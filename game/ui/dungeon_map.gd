class_name DungeonMap
extends Node2D
## Karte der bekannten Räume. Klein oben rechts, mit der Taste M oder durch
## Antippen groß in der Mitte. Groß zeigt sie auch Schlüssel und Bosse und hält
## das Spiel an, bis die nächste Eingabe sie wieder schließt.

const CELL := Vector2(17, 13)
const ROOM := Vector2(13, 9)
const MARGIN := 12.0
## Rand um die kleine Karte, der beim Antippen noch zählt.
const TOUCH_MARGIN := 10.0
const LARGE_MARGIN := 36.0
const MAX_SCALE := 5.0
const OPEN_TIME := 0.35
const CLOSE_TIME := 0.18
const BACKDROP := Color(0.03, 0.035, 0.07, 0.85)
const BONE := Color("f3ead8")

var dungeon: Dungeon
var is_open := false

## 0 ist klein, 1 ist groß. Schwingt beim Öffnen kurz über 1 hinaus.
var _openness := 0.0
var _tween: Tween


func _ready() -> void:
	# Läuft weiter, während die große Karte das Spiel anhält.
	process_mode = PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	# Die Browser-Anbindung kann das Spiel fortsetzen, während die Karte offen ist.
	if is_open and not get_tree().paused:
		close()
	queue_redraw()


## Vor den Bedienelementen, damit dieselbe Eingabe nicht auch noch angreift.
func _input(event: InputEvent) -> void:
	if is_open:
		if _is_press(event):
			close()
			get_viewport().set_input_as_handled()
	elif not get_tree().paused and _opens(event):
		open()
		get_viewport().set_input_as_handled()


func open() -> void:
	is_open = true
	get_tree().paused = true
	_animate(1.0, OPEN_TIME, Tween.TRANS_BACK)


## Das Spiel läuft erst weiter, wenn die Karte die Sicht wieder freigibt.
func close() -> void:
	is_open = false
	_animate(0.0, CLOSE_TIME, Tween.TRANS_CUBIC)
	_tween.tween_callback(func() -> void: get_tree().paused = false)


func small_area() -> Rect2:
	var area := Rect2(Vector2.ZERO, _size(_known_cells(_known_rooms())))
	area.position = Vector2(get_viewport_rect().size.x - MARGIN - area.size.x, MARGIN)
	return area


func is_boss_marked(plan: RoomPlan) -> bool:
	return _is_visited(plan) and plan.kind in [RoomTemplate.Kind.MINIBOSS, RoomTemplate.Kind.BOSS]


## Nur Schlüssel, die noch im Raum liegen.
func is_key_marked(plan: RoomPlan) -> bool:
	return _is_visited(plan) and plan.key != RoomPlan.NONE and plan.key not in Dungeon.run.keys


## Schlüssel um [param center], auch für die Anzeige der eingesammelten.
static func draw_key(canvas: CanvasItem, center: Vector2, tint: Color, zoom := 1.0) -> void:
	var ring := center - Vector2(4.5, 0) * zoom
	canvas.draw_arc(ring, 3.5 * zoom, 0, TAU, 16, tint, 2.0 * zoom)
	canvas.draw_line(ring + Vector2(3, 0) * zoom, ring + Vector2(12, 0) * zoom, tint, 2.0 * zoom)
	canvas.draw_line(ring + Vector2(11, 0) * zoom, ring + Vector2(11, 4) * zoom, tint, 2.0 * zoom)


func _is_press(event: InputEvent) -> bool:
	return event.is_pressed() and not event.is_echo() and (event is InputEventKey
		or event is InputEventScreenTouch or event is InputEventJoypadButton)


func _opens(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return event.pressed and small_area().grow(TOUCH_MARGIN).has_point(event.position)
	return event.is_action_pressed("map")


func _animate(target: float, seconds: float, curve: Tween.TransitionType) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale()
	_tween.tween_property(self, "_openness", target, seconds) \
		.set_trans(curve).set_ease(Tween.EASE_OUT)


## Besuchte Räume sind hell, ihre Nachbarn angedeutet, der Rest bleibt unbekannt.
func _draw() -> void:
	var shown := clampf(_openness, 0.0, 1.0)
	draw_rect(get_viewport_rect(), Color(BACKDROP, BACKDROP.a * shown))
	var known := _known_rooms()
	var cells := _known_cells(known)
	var small := small_area()
	var screen := get_viewport_rect().size
	var fit := (screen - Vector2.ONE * LARGE_MARGIN * 2) / small.size
	var large_zoom := minf(MAX_SCALE, minf(fit.x, fit.y))
	var large_corner := (screen - small.size * large_zoom) / 2.0
	var zoom := lerpf(1.0, large_zoom, _openness)
	var origin := small.position.lerp(large_corner, _openness) - Vector2(cells.position) * CELL * zoom

	for plan in known:
		if plan.parent != RoomPlan.NONE:
			var parent := Dungeon.run.layout.rooms[plan.parent]
			if parent in known and (_is_visited(plan) or _is_visited(parent)):
				var locked := plan.lock != RoomPlan.NONE and plan.lock not in Dungeon.run.opened_locks
				draw_line(_box(origin, zoom, plan).get_center(), _box(origin, zoom, parent).get_center(),
					Door.key_color(plan.lock) if locked else Color(1, 1, 1, 0.4), 2.0 * zoom)
	for plan in known:
		var box := _box(origin, zoom, plan)
		draw_rect(box, Color("14151f"))
		draw_rect(box, Color(_room_color(plan), 0.85 if _is_visited(plan) else 0.3))
		if dungeon.current and dungeon.current.plan == plan:
			draw_rect(box, Color.WHITE, false, lerpf(1.5, 3.0, shown))
		if shown > 0.0:
			_draw_marks(plan, box, zoom, shown)


func _draw_marks(plan: RoomPlan, box: Rect2, zoom: float, alpha: float) -> void:
	if is_boss_marked(plan):
		var beaten := dungeon.rooms[plan.id].is_cleared
		_draw_skull(box.get_center(), zoom * 0.5, plan.kind == RoomTemplate.Kind.BOSS,
			alpha * (0.35 if beaten else 1.0))
	if is_key_marked(plan):
		# Dunkle Plakette, sonst verschwindet ein goldener Schlüssel im goldenen Raum.
		var badge := Rect2(box.get_center(), Vector2.ZERO).grow_individual(
			5.0 * zoom, 3.0 * zoom, 5.0 * zoom, 3.0 * zoom)
		draw_rect(badge, Color(Masonry.OUTLINE, alpha))
		draw_key(self, badge.get_center(), Color(Door.key_color(plan.key), alpha), zoom * 0.5)


## Der Boss trägt Hörner, der Miniboss nicht.
func _draw_skull(center: Vector2, zoom: float, horned: bool, alpha: float) -> void:
	var bone := Color(BONE, alpha)
	var hollow := Color(Masonry.OUTLINE, alpha)
	draw_set_transform(center, 0.0, Vector2.ONE * zoom)
	if horned:
		for side: float in [-1.0, 1.0]:
			draw_colored_polygon(PackedVector2Array([
				Vector2(side * 3, -4), Vector2(side * 5.5, -1.5), Vector2(side * 8, -7)]), bone)
	draw_circle(Vector2(0, -1), 5, bone)
	draw_rect(Rect2(-3, 3, 6, 3), bone)
	for side: float in [-1.0, 1.0]:
		draw_circle(Vector2(side * 2, -0.5), 1.4, hollow)
		draw_line(Vector2(side, 4), Vector2(side, 6), hollow, 0.6)
	draw_set_transform(Vector2.ZERO)


func _box(origin: Vector2, zoom: float, plan: RoomPlan) -> Rect2:
	return Rect2(origin + Vector2(plan.cell) * CELL * zoom, ROOM * zoom)


func _known_rooms() -> Array[RoomPlan]:
	var layout := Dungeon.run.layout
	return layout.rooms.filter(func(plan: RoomPlan) -> bool:
		return _is_visited(plan) or layout.neighbours(plan).any(_is_visited))


## Belegte Rasterfelder, die Größe zählt vom ersten bis zum letzten Feld.
func _known_cells(known: Array[RoomPlan]) -> Rect2i:
	var cells := Rect2i(known[0].cell, Vector2i.ZERO)
	for plan in known:
		cells = cells.expand(plan.cell)
	return cells


func _size(cells: Rect2i) -> Vector2:
	return Vector2(cells.size) * CELL + ROOM


func _is_visited(plan: RoomPlan) -> bool:
	return plan.id in Dungeon.run.visited


func _room_color(plan: RoomPlan) -> Color:
	if _is_visited(plan):
		match plan.kind:
			RoomTemplate.Kind.MINIBOSS, RoomTemplate.Kind.BOSS: return Color("e05c5c")
			RoomTemplate.Kind.ITEM: return Color("d9b44a")
			RoomTemplate.Kind.START: return Color("5fa8a0")
	return Color("8a8fb5")
