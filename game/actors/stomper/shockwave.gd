class_name Shockwave
extends Node2D
## Ring, der über den Boden läuft. Trifft nur, wo er gerade ist: durchrollen hilft.
## Wände halten ihn auf, dahinter ist man sicher.

const START_RADIUS := 10.0
const BAND := 3.0
## So viele Strahlen messen, wie weit der Ring in jede Richtung kommt.
const RAYS := 48

var data: AttackData
var target_group := &""

var _radius := START_RADIUS
var _already_hit: Array[Node] = []
var _limits := PackedFloat32Array()


func _ready() -> void:
	for i in RAYS:
		_limits.append(_free_length(Vector2.from_angle(TAU * i / RAYS)))
	add_child(Glow.layer(_draw_ring, true))


func _physics_process(delta: float) -> void:
	_radius += data.projectile_speed * delta
	if _radius > data.reach:
		queue_free()
		return
	for node in get_tree().get_nodes_in_group(target_group):
		var target := node as Actor
		var distance := global_position.distance_to(target.global_position)
		if target not in _already_hit and absf(distance - _radius) <= BAND + target.radius * 0.6 \
				and distance <= _free_length(global_position.direction_to(target.global_position)) \
				and target.receive_hit(data, global_position):
			_already_hit.append(target)


## Strecke bis zur nächsten Wand, höchstens die Reichweite.
func _free_length(direction: Vector2) -> float:
	var ray := PhysicsRayQueryParameters2D.create(
		global_position, global_position + direction * data.reach, Projectile.WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	return global_position.distance_to(wall.position) if wall else INF


func _process(_delta: float) -> void:
	(get_child(0) as Node2D).queue_redraw()


func _draw_ring(canvas: Node2D) -> void:
	var fade := clampf((data.reach - _radius) / 25.0, 0.0, 1.0)
	for part: Vector3 in [Vector3(-5, 3, 0.3), Vector3(0, 5, 0.9), Vector3(1, 2, 1)]:
		var tint := Color(Glow.DANGER if part.y > 2 else Glow.DANGER_BRIGHT, part.z * fade)
		for arc in _arcs(maxf(1.0, _radius + part.x)):
			canvas.draw_polyline(arc, tint, part.y)


## Der Ring ohne die Stücke, die eine Wand schon aufgehalten hat.
func _arcs(radius: float) -> Array[PackedVector2Array]:
	var result: Array[PackedVector2Array] = []
	var arc := PackedVector2Array()
	for i in RAYS + 1:
		if _limits[i % RAYS] >= radius:
			arc.append(Vector2.from_angle(TAU * i / RAYS) * radius)
		if arc and (_limits[i % RAYS] < radius or i == RAYS):
			if arc.size() > 1:
				result.append(arc)
			arc = PackedVector2Array()
	return result
