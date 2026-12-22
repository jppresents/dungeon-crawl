class_name Warden
extends Enemy
## Wächterstein: greift nicht an, macht aber Verbündete unverwundbar und flieht.

@export var ward_range := 170.0
@export var max_links := 2
@export var flee_distance := 120.0

## Wen er gerade schützt, für die Darstellung.
var links: Array[Enemy] = []


func _physics_process(delta: float) -> void:
	links.clear()
	super(delta)


func _decide(target: Actor) -> Vector2:
	var allies := _allies()
	for ally in allies:
		if links.size() < max_links \
				and global_position.distance_to(ally.global_position) <= ward_range:
			ally.ward()
			links.append(ally)
	if global_position.distance_to(target.global_position) < flee_distance:
		return _escape(target.global_position) * speed
	if allies and links.is_empty():
		return steer(global_position.direction_to(allies[0].global_position)) * speed
	return Vector2.ZERO


## Verbündete, die nächsten zuerst. Wächtersteine schützen sich nicht gegenseitig.
func _allies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and not enemy is Warden and not enemy.is_dead() and enemy.is_physics_processing():
			result.append(enemy)
	result.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return global_position.distance_squared_to(a.global_position) \
			< global_position.distance_squared_to(b.global_position))
	return result


## In der Ecke zieht es ihn zur Raummitte, damit er nicht in der Wand festläuft.
func _escape(from: Vector2) -> Vector2:
	var away := from.direction_to(global_position)
	if arena.has_area() and not arena.grow(-radius - FEELER).has_point(global_position):
		away += global_position.direction_to(arena.get_center()) * 0.9
	return steer(away)
