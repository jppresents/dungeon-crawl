class_name DashSkill
extends BossSkill
## Klingenstoß: kurzer, schneller Stoß, wie der Umkreiser.

@export var dash_speed := 300.0


func lane() -> float:
	return dash_speed * data.active + data.reach


func velocity(boss: Boss) -> Vector2:
	match boss.attack.phase:
		AttackRunner.Phase.WINDUP: return -boss.attack.direction * 20.0
		AttackRunner.Phase.ACTIVE: return boss.attack.direction * dash_speed
	return Vector2.ZERO
