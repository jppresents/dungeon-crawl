class_name Charger
extends Enemy
## Rammbock: zielt, rennt geradeaus und kann nicht mehr lenken. Prallt er gegen
## Wand oder Säule, ist er benommen.

@export var charge_speed := 270.0
@export var charge_distance := 170.0
@export var stun_time := 1.8
## Anteil des Ausholens, ab dem die Richtung feststeht.
@export_range(0, 1) var lock_at := 0.65


func is_charging() -> bool:
	return attack.phase == AttackRunner.Phase.ACTIVE


func _physics_process(delta: float) -> void:
	super(delta)
	if attack.phase != AttackRunner.Phase.ACTIVE:
		return
	for i in get_slide_collision_count():
		var bump := get_slide_collision(i)
		if bump.get_normal().dot(attack.direction) > -0.5:
			continue
		if bump.get_collider() is Actor:
			attack.finish()
		else:
			stun(stun_time)
			_cooldown_left = attack_cooldown
		return


func _decide(target: Actor) -> Vector2:
	var clear := has_clear_line(target.global_position)
	if clear and _cooldown_left <= 0.0 \
			and global_position.distance_to(target.global_position) <= charge_distance:
		start_attack(facing)
		return Vector2.ZERO
	return steer(facing) * speed


func _while_attacking(target: Actor) -> void:
	if attack.phase == AttackRunner.Phase.WINDUP and attack.progress() < lock_at:
		_look_at(target)
		attack.direction = facing


func _attack_velocity() -> Vector2:
	match attack.phase:
		AttackRunner.Phase.WINDUP: return -attack.direction * 14.0
		AttackRunner.Phase.ACTIVE: return attack.direction * charge_speed
	return Vector2.ZERO
