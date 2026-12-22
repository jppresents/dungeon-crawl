class_name Mortar
extends RangedEnemy
## Mörser: wirft im Bogen über Säulen. Der Einschlag ist am Boden markiert.

@export var flight_time := 0.95

var _aim := Vector2.ZERO


## Schießt über alles hinweg.
func has_clear_line(_point: Vector2) -> bool:
	return true


func _while_attacking(target: Actor) -> void:
	super(target)
	if attack.phase == AttackRunner.Phase.WINDUP:
		_aim = inside(target.global_position)


func _launch_projectile() -> void:
	var shell := MortarShell.new()
	shell.data = attack.data
	shell.target_group = target_group
	shell.flight_time = flight_time
	shell.position = _aim
	shell.start = global_position - _aim
	get_parent().add_child(shell)
