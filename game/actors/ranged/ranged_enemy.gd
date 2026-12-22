class_name RangedEnemy
extends Enemy
## Hält Abstand und schießt. Zielt beim Ausholen mit und legt sich kurz vor dem
## Schuss fest, damit man noch zur Seite kann.

## Näher als das: zurückweichen.
@export var min_distance := 80.0
## Weiter als das: herankommen. Klein genug, dass der Schütze im Bild bleibt.
@export var max_distance := 115.0
## Anteil des Ausholens, ab dem die Schussrichtung feststeht.
@export_range(0, 1) var lock_at := 0.6


func has_locked_aim() -> bool:
	return attack.phase != AttackRunner.Phase.WINDUP or attack.progress() >= lock_at


func _decide(target: Actor) -> Vector2:
	var distance := global_position.distance_to(target.global_position)
	var clear := has_clear_line(target.global_position)
	if clear and distance <= max_distance and _cooldown_left <= 0.0:
		start_attack(facing)
		return Vector2.ZERO
	if not clear:
		# Schräg gehen, um hinter der Säule hervorzukommen.
		return facing.rotated(PI / 4) * speed
	if distance > max_distance:
		return facing * speed
	if distance < min_distance:
		return -facing * speed
	return Vector2.ZERO


func _while_attacking(target: Actor) -> void:
	if not has_locked_aim():
		facing = global_position.direction_to(target.global_position)
		attack.direction = facing
