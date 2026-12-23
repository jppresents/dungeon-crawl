class_name Orbiter
extends Enemy
## Umkreiser: zieht seine Bahn um den Spieler, stößt kurz hinein und weicht zurück.

@export var orbit := 72.0
@export var dash_speed := 290.0


func _ready() -> void:
	super()
	_side = 1.0 if get_instance_id() % 2 else -1.0
	_cooldown_left = attack_cooldown


func _decide(target: Actor) -> Vector2:
	var distance := global_position.distance_to(target.global_position)
	if _cooldown_left <= 0.0 and distance <= orbit + 5.0 \
			and has_clear_path(target.global_position):
		start_attack(facing)
		return Vector2.ZERO
	return circle_around(target, orbit) * speed


func _attack_velocity() -> Vector2:
	match attack.phase:
		AttackRunner.Phase.WINDUP: return -attack.direction * 20.0
		AttackRunner.Phase.ACTIVE: return attack.direction * dash_speed
	return Vector2.ZERO
