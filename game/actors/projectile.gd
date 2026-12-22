class_name Projectile
extends Node2D
## Fliegt geradeaus und trifft das erste Ziel oder eine Wand.
## Wer gerade unverwundbar ist, wird durchflogen.

const RADIUS := 4.0
const MAX_LIFETIME := 4.0
const WALL_MASK := 1

var data: AttackData
var direction := Vector2.RIGHT
var target_group := &""

var _lifetime := 0.0


func _physics_process(delta: float) -> void:
	var from := global_position
	var to := from + direction * data.projectile_speed * delta
	_lifetime += delta
	for node in get_tree().get_nodes_in_group(target_group):
		var target := node as Actor
		var nearest := Geometry2D.get_closest_point_to_segment(target.global_position, from, to)
		if nearest.distance_to(target.global_position) <= RADIUS + target.radius \
				and target.receive_hit(data, target.global_position - direction):
			queue_free()
			return
	var ray := PhysicsRayQueryParameters2D.create(from, to, WALL_MASK)
	if get_world_2d().direct_space_state.intersect_ray(ray) or _lifetime > MAX_LIFETIME:
		queue_free()
	global_position = to


func _draw() -> void:
	draw_circle(Vector2.ZERO, RADIUS + 2, Color(1, 0.75, 0.3, 0.35))
	draw_circle(Vector2.ZERO, RADIUS, Color(1, 0.9, 0.6))
