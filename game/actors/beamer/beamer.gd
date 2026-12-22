class_name Beamer
extends Enemy
## Strahler: steht fest und dreht einen Dauerstrahl langsam dem Spieler nach.
## Säulen halten den Strahl auf.

const BEAM_WIDTH := 4.0
const MAX_LENGTH := 600.0

@export var sight := 260.0
## Bogenmaß pro Sekunde. Wer läuft, ist schneller.
@export var turn_speed := 0.55

var _has_hit := false


## Von hier bis zur nächsten Wand.
func beam_length() -> float:
	var ray := PhysicsRayQueryParameters2D.create(global_position,
		global_position + attack.direction * MAX_LENGTH, Projectile.WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	return global_position.distance_to(wall.position) if wall else MAX_LENGTH


func _physics_process(delta: float) -> void:
	super(delta)
	if attack.phase != AttackRunner.Phase.ACTIVE or _has_hit:
		return
	var tip := global_position + attack.direction * beam_length()
	for target in living_targets():
		var nearest := Geometry2D.get_closest_point_to_segment(
			target.global_position, global_position, tip)
		if nearest.distance_to(target.global_position) <= BEAM_WIDTH + target.radius \
				and target.receive_hit(attack.data, nearest - attack.direction):
			_has_hit = true


func _decide(target: Actor) -> Vector2:
	if _cooldown_left <= 0.0 and has_clear_line(target.global_position) \
			and global_position.distance_to(target.global_position) <= sight:
		_has_hit = false
		start_attack(facing)
	return Vector2.ZERO


func _while_attacking(target: Actor) -> void:
	if attack.phase == AttackRunner.Phase.RECOVERY:
		return
	var wanted := global_position.direction_to(target.global_position).angle()
	attack.direction = Vector2.from_angle(rotate_toward(attack.direction.angle(), wanted,
		turn_speed * get_physics_process_delta_time()))
	facing = attack.direction


## Der Strahl trifft selbst, es fliegt nichts los.
func _launch_projectile() -> void:
	pass
