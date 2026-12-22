class_name DungeonGround
extends Node2D
## Zeichnet, was zwischen den Räumen liegt: Mauerwerk und Gänge. Unbekannte Räume
## sind von massivem Mauerwerk nicht zu unterscheiden.

## So weit reicht das Mauerwerk nach außen, mehr als ein halber Bildschirm.
const OUTSIDE := 480.0

var layout: DungeonLayout
var rooms: Array[DungeonRoom] = []


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	add_child(Glow.darkness())
	for plan in layout.rooms:
		if plan.parent != RoomPlan.NONE:
			_block_corridor_light(plan)


## Die Sperren liegen an der Außenkante, damit die Mauern selbst beleuchtet sind.
func _block_corridor_light(plan: RoomPlan) -> void:
	var area := layout.corridor(plan)
	var side := _side(plan) * DungeonLayout.WALL
	var outer := area.grow_individual(side.x, side.y, side.x, side.y)
	var along := area.size * (Vector2.ONE - _side(plan))
	add_child(Masonry.light_blocker([outer.position, outer.position + along]))
	add_child(Masonry.light_blocker([outer.end - along, outer.end]))


## Quer zum Gang.
func _side(plan: RoomPlan) -> Vector2:
	return DungeonLayout.direction(layout.rooms[plan.parent], plan).orthogonal().abs()


func _draw() -> void:
	var known: Array[RoomPlan] = []
	var corridors: Array[RoomPlan] = []
	var everything := layout.rooms[0].rect()
	for plan in layout.rooms:
		everything = everything.merge(plan.rect())
		if rooms[plan.id].visible:
			known.append(plan)
		if plan.parent != RoomPlan.NONE and (rooms[plan.id].visible or rooms[plan.parent].visible):
			corridors.append(plan)
	Masonry.draw_crown(self, everything.grow(OUTSIDE))
	for plan in known:
		draw_rect(plan.rect().grow_individual(2, DungeonLayout.WALL + 2, 2, 2), Masonry.OUTLINE)
	for plan in corridors:
		_draw_corridor(plan)


func _draw_corridor(plan: RoomPlan) -> void:
	var area := layout.corridor(plan)
	var side := _side(plan)
	var front := Rect2(area.position - Vector2(0, DungeonLayout.WALL),
		Vector2(area.size.x, DungeonLayout.WALL))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([layout.level_seed, plan.id, "corridor"])
	var outline := area.merge(front) if side.y > 0.0 else area
	draw_rect(outline.grow_individual(side.x * 2, side.y * 2, side.x * 2, side.y * 2), Masonry.OUTLINE)
	Masonry.draw_floor(self, area, rng)
	if side.y > 0.0:
		Masonry.draw_front(self, front)
