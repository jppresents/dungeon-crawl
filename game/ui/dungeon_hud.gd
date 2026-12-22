class_name DungeonHud
extends Hud
## Ergänzt Schlüssel und eine kleine Karte der bekannten Räume oben rechts.

const CELL := Vector2(17, 13)
const ROOM := Vector2(13, 9)
const MARGIN := 12.0

var dungeon: Dungeon


func _status() -> String:
	var text := "Level %d" % Dungeon.run.layout.level_seed
	var room := dungeon.current
	if room and room.is_fighting and room.plan.waves.size() > 1:
		text += "   Welle %d/%d" % [room.wave, room.plan.waves.size()]
	return text


func _draw() -> void:
	super()
	_draw_keys()
	_draw_map()


func _draw_keys() -> void:
	var x := 24.0 + player.max_health * 14
	for key in Dungeon.run.unused_keys():
		var tint := Door.key_color(key)
		draw_arc(Vector2(x, 16), 3.5, 0, TAU, 12, tint, 2.0)
		draw_line(Vector2(x + 3, 16), Vector2(x + 12, 16), tint, 2.0)
		draw_line(Vector2(x + 11, 16), Vector2(x + 11, 20), tint, 2.0)
		x += 20


## Besuchte Räume sind hell, ihre Nachbarn angedeutet, der Rest bleibt unbekannt.
func _draw_map() -> void:
	var run := Dungeon.run
	var known: Array[RoomPlan] = []
	for plan in run.layout.rooms:
		if _is_visited(plan) or run.layout.neighbours(plan).any(_is_visited):
			known.append(plan)
	var right := known[0].cell.x
	var top := known[0].cell.y
	for plan in known:
		right = maxi(right, plan.cell.x)
		top = mini(top, plan.cell.y)
	var origin := Vector2(get_viewport_rect().size.x - MARGIN - ROOM.x, MARGIN) \
		- Vector2(right, top) * CELL
	for plan in known:
		if plan.parent != RoomPlan.NONE:
			var parent := run.layout.rooms[plan.parent]
			if parent in known and (_is_visited(plan) or _is_visited(parent)):
				var locked := plan.lock != RoomPlan.NONE and plan.lock not in run.opened_locks
				draw_line(_on_map(origin, plan), _on_map(origin, parent),
					Door.key_color(plan.lock) if locked else Color(1, 1, 1, 0.4), 2.0)
	for plan in known:
		var box := Rect2(origin + Vector2(plan.cell) * CELL, ROOM)
		var is_here := dungeon.current and dungeon.current.plan == plan
		draw_rect(box, Color("14151f"))
		draw_rect(box, Color(_map_color(plan), 0.85 if _is_visited(plan) else 0.3))
		if is_here:
			draw_rect(box, Color.WHITE, false, 1.5)


func _on_map(origin: Vector2, plan: RoomPlan) -> Vector2:
	return origin + Vector2(plan.cell) * CELL + ROOM / 2.0


func _is_visited(plan: RoomPlan) -> bool:
	return plan.id in Dungeon.run.visited


func _map_color(plan: RoomPlan) -> Color:
	if _is_visited(plan):
		match plan.kind:
			RoomTemplate.Kind.MINIBOSS, RoomTemplate.Kind.BOSS: return Color("e05c5c")
			RoomTemplate.Kind.ITEM: return Color("d9b44a")
			RoomTemplate.Kind.START: return Color("5fa8a0")
	return Color("8a8fb5")
