class_name BurrowSkill
extends BossSkill
## Eingraben: folgt dem Spieler unter der Erde, hält an und bricht dort hervor.

## Anteile des Ausholens: ab wann er unten ist und ab wann er stillhält.
@export_range(0, 1) var dug_in_at := 0.15
@export_range(0, 1) var settled_at := 0.64
@export var dig_speed := 185.0

var _goal := Vector2.ZERO


func begin(_boss: Boss, target: Actor) -> void:
	_goal = target.global_position


func while_attacking(_boss: Boss, target: Actor) -> void:
	_goal = target.global_position


func hides(boss: Boss) -> bool:
	return boss.attack.phase == AttackRunner.Phase.WINDUP and boss.attack.progress() >= dug_in_at


## Steht die Stelle fest, an der er hervorbricht?
func is_settled(boss: Boss) -> bool:
	return hides(boss) and boss.attack.progress() >= settled_at


## Unter Figuren hindurch, aber nicht unter Mauern.
func hidden_mask(walking_mask: int) -> int:
	return walking_mask & ~Enemy.ACTOR_LAYERS


func velocity(boss: Boss) -> Vector2:
	if not hides(boss) or is_settled(boss):
		return Vector2.ZERO
	var offset := _goal - boss.global_position
	if offset.length() < 6.0:
		return Vector2.ZERO
	return boss.approach(_goal) * dig_speed
