class_name MortarSkill
extends BossSkill
## Bogenwurf: eine Salve über alle Säulen hinweg, ein Einschlag auf dem Spieler und je
## einer links und rechts davon. Rückwärts oder vorwärts ausweichen hilft.

@export var flight_time := 1.0

var _aim := Vector2.ZERO


func begin(_boss: Boss, target: Actor) -> void:
	_aim = target.global_position


func while_attacking(boss: Boss, target: Actor) -> void:
	if boss.attack.phase == AttackRunner.Phase.WINDUP:
		_aim = target.global_position


func launch(boss: Boss) -> void:
	var across := boss.global_position.direction_to(_aim).orthogonal() * data.reach * 1.7
	for side: float in [0.0, -1.0, 1.0]:
		var shell := MortarShell.new()
		shell.data = data
		shell.target_group = boss.target_group
		shell.flight_time = flight_time
		shell.position = boss.inside(_aim + across * side)
		shell.start = boss.global_position - shell.position
		boss.get_parent().add_child(shell)
