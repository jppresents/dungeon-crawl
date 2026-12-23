class_name MeleeEnemy
extends Enemy
## Läuft heran, kündigt den Schlag an, schlägt zu, erholt sich.

@export var attack_distance := 28.0


func _decide(target: Actor) -> Vector2:
	if _cooldown_left > 0.0:
		return Vector2.ZERO
	if global_position.distance_to(target.global_position) <= attack_distance and can_reach(target):
		start_attack(facing)
		return Vector2.ZERO
	return approach(target.global_position) * speed
