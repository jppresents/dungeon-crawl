class_name DungeonMap
extends Node2D
## Karte der bekannten Räume. Klein oben rechts, mit der Taste M oder durch
## Antippen groß in der Mitte. Groß zeigt sie auch, was in den Räumen ist, und hält
## das Spiel an, bis die nächste Eingabe sie wieder schließt.
## Regeln für Symbole und Räume: docs/map.md

const GuardianView := preload("res://actors/melee/melee_enemy_view.gd")

const CELL := Vector2(17, 13)
const ROOM := Vector2(13, 9)
const MARGIN := 12.0
## Rand um die kleine Karte, der beim Antippen noch zählt.
const TOUCH_MARGIN := 10.0
const LARGE_MARGIN := 16.0
## Hat Platz für den Kopf des Bosses in ICON_ZOOM.
const LARGE_ROOM := Vector2(64, 40)
const MIN_GAP := 6.0
const MAX_GAP := 16.0
## Symbole sind die Grafiken aus dem Spiel, höchstens in dieser Vergrößerung.
const ICON_ZOOM := 1.5
const OPEN_TIME := 0.35
const CLOSE_TIME := 0.18
const BACKDROP := Color(0.03, 0.035, 0.07, 0.85)
const FRAME := Color("8b8f9c")
const FRAME_HERE := Color.WHITE
## Dunkelt den Boden ab, damit Symbole und Rahmen hervortreten.
const FLOOR_DARKNESS := 0.45
## Bekannt, aber noch nicht besucht.
const UNVISITED := Color(0.45, 0.45, 0.5)
const BEATEN_ALPHA := 0.4
const BOSS_HEADS: Dictionary[RoomTemplate.Kind, Texture2D] = {
	RoomTemplate.Kind.MINIBOSS: preload("res://assets/miniboss_head_front.png"),
	RoomTemplate.Kind.BOSS: preload("res://assets/boss_head_front.png"),
}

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
	if is_open and Coop.session == null and not get_tree().paused:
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
	# Im Koop läuft das Spiel für die anderen weiter.
	get_tree().paused = Coop.session == null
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
	return _is_visited(plan) and plan.kind in BOSS_HEADS


## Nur Schlüssel, die noch im Raum liegen.
func is_key_marked(plan: RoomPlan) -> bool:
	return _is_visited(plan) and plan.key != RoomPlan.NONE and plan.key not in Dungeon.run.keys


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
	var large := _large_grid(cells.size)
	var room := ROOM.lerp(large[&"size"], _openness)
	var pitch := CELL.lerp(large[&"pitch"], _openness)
	var origin := small_area().position.lerp(large[&"corner"], _openness) - Vector2(cells.position) * pitch
	var box := func(plan: RoomPlan) -> Rect2: return Rect2(origin + Vector2(plan.cell) * pitch, room)

	for plan in known:
		if plan.parent != RoomPlan.NONE:
			var parent := Dungeon.run.layout.rooms[plan.parent]
			if parent in known and (_is_visited(plan) or _is_visited(parent)):
				var locked := plan.lock != RoomPlan.NONE and plan.lock not in Dungeon.run.opened_locks
				draw_line(box.call(plan).get_center(), box.call(parent).get_center(),
					Door.key_color(plan.lock) if locked else Color(1, 1, 1, 0.4), lerpf(2.0, 10.0, shown))
	var large_room: Vector2 = large[&"size"]
	var icon_zoom := _icon_zoom(large_room.x / LARGE_ROOM.x) * room.x / large_room.x
	for plan in known:
		var area: Rect2 = box.call(plan)
		_draw_room(plan, area, shown)
		if shown > 0.0:
			_draw_icon(plan, area.get_center(), icon_zoom, shown)
	draw_set_transform(Vector2.ZERO)
	_draw_players(box, lerpf(1.0, 2.0, shown))


## Im Koop: wo die anderen sind, in ihrer Farbe.
func _draw_players(box: Callable, zoom: float) -> void:
	for player in Player.all(get_tree()):
		var room := dungeon.room_at(player.global_position)
		if not player.is_remote or room == null:
			continue
		var plan := room.plan
		var area: Rect2 = box.call(plan)
		var share := (player.global_position - plan.rect().position) / plan.rect().size
		var dot := Vector2.ONE * 2.0 * zoom
		draw_rect(Rect2((area.position + area.size * share - dot / 2.0).round(), dot), player.glow)


## Klein ist ein Raum eine Farbfläche, groß gekachelter Boden wie im Spiel.
func _draw_room(plan: RoomPlan, area: Rect2, shown: float) -> void:
	draw_rect(area, Color("14151f"))
	draw_rect(area, Color(_room_color(plan), 0.85 if _is_visited(plan) else 0.3))
	if shown > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([Dungeon.run.layout.level_seed, plan.id, "map"])
		var tint: Color = DungeonRoomView.TINTS.get(plan.kind, Color.WHITE) \
			if _is_visited(plan) else UNVISITED
		# Immer in voller Größe kacheln, sonst springt das Muster in der Animation.
		draw_set_transform(area.position, 0.0, area.size / LARGE_ROOM)
		Masonry.draw_floor(self, Rect2(Vector2.ZERO, LARGE_ROOM), rng,
			Color(tint.darkened(FLOOR_DARKNESS), shown))
		draw_set_transform(Vector2.ZERO)
	var is_here := dungeon.current and dungeon.current.plan == plan
	draw_rect(area, FRAME_HERE if is_here else FRAME, false, lerpf(1.0, 2.0, shown))


## Abgerundet, bis ein Spritepixel ganze Bildschirmpixel füllt. Sonst wären die
## Pixel eines Symbols verschieden groß.
func _icon_zoom(shrink: float) -> float:
	var screen_scale := get_viewport().get_screen_transform().get_scale().x
	return maxf(1.0, floorf(ICON_ZOOM * shrink * screen_scale + 0.01)) / screen_scale


## Jedes Symbol zeichnet dieselbe Funktion wie im Spiel.
func _draw_icon(plan: RoomPlan, center: Vector2, zoom: float, alpha: float) -> void:
	draw_set_transform(center.round(), 0.0, Vector2.ONE * zoom)
	if is_boss_marked(plan):
		var beaten := dungeon.rooms[plan.id].is_cleared
		GuardianView.draw_portrait(self, BOSS_HEADS[plan.kind],
			Masonry.OUTLINE if beaten else Glow.DANGER, alpha * (BEATEN_ALPHA if beaten else 1.0))
	if is_key_marked(plan):
		Pickup.draw_key(self, plan.key, alpha)
	draw_set_transform(Vector2.ZERO)


## Größe, Abstand und Ecke der großen Karte. Erst rücken die Räume zusammen, nur
## bei sehr langen Leveln werden sie auch kleiner.
func _large_grid(steps: Vector2i) -> Dictionary[StringName, Vector2]:
	var space := get_viewport_rect().size - Vector2.ONE * LARGE_MARGIN * 2
	var gaps := Vector2(steps)
	var free := (space - LARGE_ROOM * (gaps + Vector2.ONE)) / gaps.max(Vector2.ONE)
	var gap := free.clampf(MIN_GAP, MAX_GAP).floor()
	var total := LARGE_ROOM * (gaps + Vector2.ONE) + gap * gaps
	var shrink := minf(1.0, minf(space.x / total.x, space.y / total.y))
	return {
		&"size": LARGE_ROOM * shrink,
		&"pitch": (LARGE_ROOM + gap) * shrink,
		&"corner": ((get_viewport_rect().size - total * shrink) / 2.0).round(),
	}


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
