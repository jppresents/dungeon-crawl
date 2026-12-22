class_name BeamSkill
extends BossSkill
## Laser: dreht einen Dauerstrahl langsam dem Spieler nach, wie der Strahler.

const HALF_WIDTH := 6.0

@export var turn_speed := 0.5

var _has_hit := false


func begin(_boss: Boss, _target: Actor) -> void:
	_has_hit = false


func while_attacking(boss: Boss, target: Actor) -> void:
	if boss.attack.phase != AttackRunner.Phase.RECOVERY:
		Beamer.follow(boss, target, turn_speed)


func after_move(boss: Boss) -> void:
	if boss.attack.phase == AttackRunner.Phase.ACTIVE and not _has_hit:
		_has_hit = Beamer.strike_along(boss, HALF_WIDTH)
