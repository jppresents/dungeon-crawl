class_name Sleeper
extends Enemy
## Schläfer: als Statue unverwundbar. Rückt nur näher, wenn der Spieler wegsieht,
## und erwacht erst, wenn jemand dicht vor ihm steht.

@export var wake_distance := 42.0


func is_stone() -> bool:
	return not is_dead() and not attack.is_running() and not is_stunned()


func is_invulnerable() -> bool:
	return super() or is_stone()


func _decide(target: Actor) -> Vector2:
	if global_position.distance_to(target.global_position) <= wake_distance and can_reach(target):
		if _cooldown_left <= 0.0:
			start_attack(facing)
		return Vector2.ZERO
	var is_watched := target.facing.dot(-facing) > 0.0
	return Vector2.ZERO if is_watched else approach(target.global_position) * speed
