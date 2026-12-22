class_name ChargeSkill
extends BossSkill
## Ansturm: rennt geradeaus, an der Wand ist er benommen. Wie der Rammbock.

@export var charge_speed := 280.0
@export var stun_time := 1.8
## Anteil des Ausholens, ab dem die Richtung feststeht.
@export_range(0, 1) var lock_at := 0.65


func while_attacking(boss: Boss, target: Actor) -> void:
	if boss.attack.phase == AttackRunner.Phase.WINDUP and boss.attack.progress() < lock_at:
		boss.attack.direction = boss.global_position.direction_to(target.global_position)
		boss.facing = boss.attack.direction


func velocity(boss: Boss) -> Vector2:
	match boss.attack.phase:
		AttackRunner.Phase.WINDUP: return -boss.attack.direction * 14.0
		AttackRunner.Phase.ACTIVE: return boss.attack.direction * charge_speed
	return Vector2.ZERO


func after_move(boss: Boss) -> void:
	if boss.attack.phase != AttackRunner.Phase.ACTIVE:
		return
	for i in boss.get_slide_collision_count():
		var bump := boss.get_slide_collision(i)
		if bump.get_normal().dot(boss.attack.direction) > -0.5:
			continue
		if bump.get_collider() is Actor:
			boss.attack.finish()
		else:
			boss.crash(stun_time)
		return
