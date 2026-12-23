class_name HubView
extends Node2D
## Aussehen der Hub-Welt: Boden, Mauern, Säulen und Zeichen. Alles liegt unter den Figuren.

## So weit reicht das Mauerwerk nach außen, mehr als ein halber Bildschirm.
const OUTSIDE := 480.0
const LAYOUT_SEED := 23
const COURT_TINT := Color(0.82, 1.0, 0.98)
const ARMORY_TINT := Color(1.0, 0.95, 0.78)
const SEAL_RADIUS := 42.0

@export var actors: Node2D


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	add_child(Glow.darkness())
	_add_runes(Hub.COURT, Hub.PORTAL, Hub.PILLARS)
	_add_runes(Hub.ARMORY, Hub.DUMMY, [])
	for at in Hub.PILLARS:
		actors.add_child(Masonry.pillar(at, Hub.PILLAR_RADIUS))
		add_child(Masonry.pillar_shadow(at, Hub.PILLAR_RADIUS))
	_block_light()


## Das Siegel liegt um [param seal], die Lampen hängen in der Nordmauer.
func _add_runes(room: Rect2, seal: Vector2, pillars: Array[Vector2]) -> void:
	var runes := Runes.new()
	runes.seal_radius = SEAL_RADIUS
	runes.position = seal
	runes.awake = true
	for pillar in pillars:
		runes.pillars.append(pillar - seal)
	for share: float in [0.25, 0.75]:
		runes.lamps.append(Vector2(room.position.x + room.size.x * share, room.position.y) - seal)
	add_child(runes)


## Die Sperren liegen an der Außenkante, damit die Mauern selbst beleuchtet sind.
func _block_light() -> void:
	var thick := DungeonLayout.WALL
	var outer := Hub.ARMORY.merge(Hub.COURT).grow(thick)
	var passage := Hub.PASSAGE.grow_individual(0, thick, 0, thick)
	var middle := passage.get_center().x
	add_child(Masonry.light_blocker([outer.position, Vector2(outer.end.x, outer.position.y),
		outer.end, Vector2(outer.position.x, outer.end.y), outer.position]))
	for edge: Array in [[outer.position.y, passage.position.y], [outer.end.y, passage.end.y]]:
		add_child(Masonry.light_blocker([Vector2(middle, edge[0]), Vector2(middle, edge[1])]))
		add_child(Masonry.light_blocker(
			[Vector2(passage.position.x, edge[1]), Vector2(passage.end.x, edge[1])]))


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	var areas: Dictionary[Rect2, Color] = {
		Hub.ARMORY: ARMORY_TINT, Hub.COURT: COURT_TINT, Hub.PASSAGE: Color.WHITE}
	Masonry.draw_crown(self, Hub.ARMORY.merge(Hub.COURT).grow(OUTSIDE))
	for area in areas:
		draw_rect(area.merge(_front(area)).grow(2), Masonry.OUTLINE)
	for area in areas:
		Masonry.draw_floor(self, area, rng, areas[area])
		if area != Hub.PASSAGE:
			Masonry.draw_decor(self, area, rng)
		Masonry.draw_front(self, _front(area))


func _front(area: Rect2) -> Rect2:
	return Rect2(area.position - Vector2(0, DungeonLayout.WALL), Vector2(area.size.x, DungeonLayout.WALL))
