class_name JumpSkill
extends BossSkill
## Sprung: über alles hinweg auf die markierte Stelle, wie der Springer.

## Anteil des Ausholens bis zum Absprung. Dann steht der Landepunkt fest.
@export_range(0, 1) var takeoff := 0.4

var landing := Vector2.ZERO


func begin(boss: Boss, target: Actor) -> void:
	landing = boss.standing_spot(target.global_position)


func while_attacking(boss: Boss, target: Actor) -> void:
	if boss.attack.phase == AttackRunner.Phase.WINDUP and not hides(boss):
		landing = boss.standing_spot(target.global_position)


func hides(boss: Boss) -> bool:
	return boss.attack.phase == AttackRunner.Phase.WINDUP and boss.attack.progress() >= takeoff


func hidden_mask(_walking_mask: int) -> int:
	return 0


## 0: Absprung, 1: Landung.
func flight(boss: Boss) -> float:
	return inverse_lerp(takeoff, 1.0, boss.attack.progress()) if hides(boss) else 0.0


func velocity(boss: Boss) -> Vector2:
	if not hides(boss):
		return Vector2.ZERO
	var left := (1.0 - boss.attack.progress()) * data.windup
	return (landing - boss.global_position) / maxf(left, boss.get_physics_process_delta_time())
