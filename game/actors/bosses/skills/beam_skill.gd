class_name BeamSkill
extends BossSkill
## Laser: dreht einen Dauerstrahl langsam dem Spieler nach, wie der Strahler.

const HALF_WIDTH := 6.0

@export var turn_speed := 0.5


func while_attacking(boss: Boss, target: Actor) -> void:
	if boss.attack.phase != AttackRunner.Phase.RECOVERY:
		Beamer.follow(boss, target, turn_speed)


func after_move(boss: Boss) -> void:
	if boss.attack.phase == AttackRunner.Phase.ACTIVE:
		Beamer.strike_along(boss, HALF_WIDTH)
