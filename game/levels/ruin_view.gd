class_name RuinView
extends Node2D
## Aussehen des Testraums.

## So weit reicht das dunkle Mauerwerk, mehr als ein halber Bildschirm.
const OUTSIDE := 420.0
const LAYOUT_SEED := 11
const LAMPS: Array[float] = [80.0, 288.0, 496.0]


func _ready() -> void:
	light_mask = Glow.GROUND_LAYER
	z_index = Glow.GROUND_Z - 1
	add_child(Glow.darkness())
	var runes := Runes.new()
	runes.position = CombatRoom.SIZE / 2.0
	for pillar in CombatRoom.PILLARS:
		runes.pillars.append(pillar - runes.position)
	for x in LAMPS:
		runes.lamps.append(Vector2(x, 0) - runes.position)
	add_child(runes)
	(owner as CombatRoom).wave_started.connect(runes.flare)
	_add_pillars.call_deferred()


func _add_pillars() -> void:
	for at in CombatRoom.PILLARS:
		get_parent().get_node("Actors").add_child(Masonry.pillar(at, CombatRoom.PILLAR_RADIUS))
		add_child(Masonry.pillar_shadow(at, CombatRoom.PILLAR_RADIUS))


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = LAYOUT_SEED
	var area := Rect2(Vector2.ZERO, CombatRoom.SIZE)
	var front := Rect2(0, -Masonry.WALL_TILE.y, area.size.x, Masonry.WALL_TILE.y)
	Masonry.draw_crown(self, area.grow(OUTSIDE))
	draw_rect(area.merge(front).grow(2), Masonry.OUTLINE)
	Masonry.draw_floor(self, area, rng)
	Masonry.draw_decor(self, area, rng)
	Masonry.draw_front(self, front)
