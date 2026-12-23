class_name DungeonRoomView
extends Node2D
## Aussehen eines Raums. Liest den Raum nur aus.

## Raumarten unterscheiden sich durch einen leichten Farbton im Boden.
const TINTS: Dictionary[RoomTemplate.Kind, Color] = {
	RoomTemplate.Kind.START: Color(0.82, 1.0, 0.98),
	RoomTemplate.Kind.ITEM: Color(1.0, 0.95, 0.78),
	RoomTemplate.Kind.MINIBOSS: Color(1.0, 0.92, 0.88),
	RoomTemplate.Kind.BOSS: Color(0.85, 0.74, 0.92),
}
const SEALS: Dictionary[RoomTemplate.Kind, float] = {
	RoomTemplate.Kind.START: 34.0,
	RoomTemplate.Kind.TRAVEL: 0.0,
	RoomTemplate.Kind.COMBAT: 42.0,
	RoomTemplate.Kind.ITEM: 26.0,
	RoomTemplate.Kind.MINIBOSS: 50.0,
	RoomTemplate.Kind.BOSS: 64.0,
}

var _runes := Runes.new()
var _standing: Array[Node2D] = []

@onready var room: DungeonRoom = get_parent()


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	var template := room.plan.template
	_runes.seal_radius = SEALS[room.plan.kind]
	_runes.pillars = template.pillars
	for side: float in [-1.0, 1.0]:
		_runes.lamps.append(Vector2(side * template.size.x / 4.0, -template.size.y / 2.0))
	add_child(_runes)
	room.wave_started.connect(_runes.flare)
	room.cleared.connect(func() -> void: _runes.awake = true)
	for at in template.pillars:
		add_child(Masonry.pillar_shadow(at, template.pillar_radius))
		_stand(Masonry.pillar(room.plan.center + at, template.pillar_radius))
	for at in template.crystals:
		_stand(Masonry.crystal(room.plan.center + at))
	for box in template.walls:
		var corners: PackedVector2Array = [box.position, Vector2(box.end.x, box.position.y),
			box.end, Vector2(box.position.x, box.end.y)]
		add_child(Masonry.light_blocker(corners, true))
		_stand(_wall(box, template.walls, false))
	for box in template.low_walls:
		_stand(_wall(box, template.low_walls, true))
	_add_shafts()
	_block_light()
	visibility_changed.connect(_show_standing)
	_show_standing()


func _wall(box: Rect2, others: Array[Rect2], is_low: bool) -> WallBlock:
	var wall := WallBlock.new(box, room.plan.center)
	wall.others = others
	wall.is_low = is_low
	wall.area = Rect2(-room.plan.template.size / 2.0, room.plan.template.size)
	return wall


## Über den Runen, damit keine Leitung in der Luft hängt.
func _add_shafts() -> void:
	if room.plan.template.shafts.is_empty():
		return
	var holes := Node2D.new()
	holes.light_mask = Glow.GROUND_LAYER
	holes.draw.connect(func() -> void:
		for box in room.plan.template.shafts:
			Masonry.draw_shaft(holes, box))
	add_child(holes)
	add_child(Glow.layer(func(canvas: Node2D) -> void:
		for box in room.plan.template.shafts:
			Masonry.draw_shaft_glow(canvas, box)))


func _stand(thing: Node2D) -> void:
	_standing.append(thing)
	room.actors.add_child(thing)


## Was bei den Figuren steht, muss dem Raum von Hand folgen.
func _show_standing() -> void:
	for thing in _standing:
		thing.visible = is_visible_in_tree()


## Licht fällt nur durch die Türen in andere Räume. Die Sperren liegen an der
## Außenkante, damit die Mauern selbst beleuchtet sind.
func _block_light() -> void:
	var half := room.plan.template.size / 2.0 + Vector2.ONE * DungeonLayout.WALL
	for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		var along := dir.orthogonal().abs()
		var gap := DungeonLayout.DOOR_WIDTH / 2.0 + DungeonLayout.WALL \
			if dir in room.door_directions else 0.0
		for side: float in [-1.0, 1.0]:
			add_child(Masonry.light_blocker([
				dir * half + along * side * gap, dir * half + along * side * half]))


func _draw() -> void:
	var size := room.plan.template.size
	var area := Rect2(-size / 2.0, size)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([Dungeon.run.layout.level_seed, room.plan.id, "floor"])
	Masonry.draw_floor(self, area, rng, TINTS.get(room.plan.kind, Color.WHITE))
	Masonry.draw_decor(self, area, rng)
	for box: Rect2 in room.plan.template.walls + room.plan.template.low_walls:
		if box.end.y < area.end.y:
			Masonry.draw_foot_shadow(self, box)
	var front := Rect2(area.position - Vector2(0, DungeonLayout.WALL), Vector2(size.x, DungeonLayout.WALL))
	if Vector2.UP not in room.door_directions:
		Masonry.draw_front(self, front)
		return
	var width := (size.x - DungeonLayout.DOOR_WIDTH) / 2.0
	Masonry.draw_front(self, Rect2(front.position, Vector2(width, front.size.y)))
	Masonry.draw_front(self, Rect2(front.end.x - width, front.position.y, width, front.size.y))
	for x: float in [-DungeonLayout.DOOR_WIDTH / 2.0 - 2, DungeonLayout.DOOR_WIDTH / 2.0]:
		draw_rect(Rect2(x, front.position.y, 2, front.size.y), Masonry.OUTLINE)
