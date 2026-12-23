class_name Jumper
extends Enemy
## Springer: duckt sich, springt über alles hinweg auf die Stelle, an der der
## Spieler stand, und braucht nach der Landung lange zum Aufrichten.

@export var jump_range := 160.0
## Anteil des Ausholens bis zum Absprung. Dann steht der Landepunkt fest.
@export_range(0, 1) var takeoff := 0.4

var landing := Vector2.ZERO

var _walking_mask := 0


func _ready() -> void:
	super()
	_walking_mask = collision_mask


func is_airborne() -> bool:
	return attack.phase == AttackRunner.Phase.WINDUP and attack.progress() >= takeoff


func is_hidden() -> bool:
	return is_airborne()


## 0: Absprung, 1: Landung.
func flight() -> float:
	return clampf(inverse_lerp(takeoff, 1.0, attack.progress()), 0.0, 1.0) if is_airborne() else 0.0


func _physics_process(delta: float) -> void:
	collision_mask = 0 if is_airborne() else _walking_mask
	collision_layer = 0 if is_airborne() else 4
	if is_airborne():
		knockback = Vector2.ZERO
	super(delta)


func _decide(target: Actor) -> Vector2:
	if _cooldown_left <= 0.0 \
			and global_position.distance_to(target.global_position) <= jump_range:
		landing = standing_spot(target.global_position)
		start_attack(facing)
		return Vector2.ZERO
	return approach(target.global_position) * speed


func _while_attacking(target: Actor) -> void:
	if attack.phase == AttackRunner.Phase.WINDUP and not is_airborne():
		landing = standing_spot(target.global_position)


func _attack_velocity() -> Vector2:
	if not is_airborne():
		return Vector2.ZERO
	var left := (1.0 - attack.progress()) * attack.data.windup
	return (landing - global_position) / maxf(left, get_physics_process_delta_time())
