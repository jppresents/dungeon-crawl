class_name ShotSkill
extends BossSkill
## Schuss: ein Fächer aus Kugeln. Dazwischen ist Platz.

@export var directions: Array[float] = [-20.0, 0.0, 20.0]
## Anteil des Ausholens, ab dem die Schussrichtung feststeht.
@export_range(0, 1) var lock_at := 0.6


func has_locked_aim(boss: Boss) -> bool:
	return boss.attack.phase != AttackRunner.Phase.WINDUP or boss.attack.progress() >= lock_at


func while_attacking(boss: Boss, target: Actor) -> void:
	if not has_locked_aim(boss):
		boss.facing = boss.global_position.direction_to(target.global_position)
		boss.attack.direction = boss.facing


func launch(boss: Boss) -> void:
	for degrees in directions:
		var ball := Projectile.new()
		ball.data = data
		ball.shooter = boss
		ball.direction = boss.attack.direction.rotated(deg_to_rad(degrees))
		ball.target_group = boss.target_group
		ball.position = boss.position + ball.direction * boss.radius
		boss.get_parent().add_child(ball)
