class_name ShieldBearer
extends MeleeEnemy
## Schildträger: von vorn prallt alles ab, aber er dreht sich nur langsam. Nach dem
## Stoß hängt der Schild herunter.

## Bogenmaß pro Sekunde.
@export var turn_speed := 1.7
@export_range(0, 360) var shield_degrees := 150.0


func has_shield_up() -> bool:
	return attack.phase != AttackRunner.Phase.RECOVERY and not is_stunned() and not is_dead()


func _blocks(from: Vector2) -> bool:
	return has_shield_up() \
		and absf(facing.angle_to(from - global_position)) <= deg_to_rad(shield_degrees) / 2.0


func _look_at(target: Actor) -> void:
	var wanted := global_position.direction_to(target.global_position).angle()
	facing = Vector2.from_angle(rotate_toward(facing.angle(), wanted,
		turn_speed * get_physics_process_delta_time()))


func _decide(target: Actor) -> Vector2:
	# Erst zudrehen, dann stoßen.
	if absf(facing.angle_to(target.global_position - global_position)) > 0.5:
		return Vector2.ZERO
	return super(target)
