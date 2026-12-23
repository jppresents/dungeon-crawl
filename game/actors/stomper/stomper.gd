class_name Stomper
extends Enemy
## Stampfer: langsam und zäh. Sein Tritt schickt eine Ringwelle über den Boden.

@export var stomp_distance := 95.0


func _decide(target: Actor) -> Vector2:
	if _cooldown_left <= 0.0 \
			and global_position.distance_to(target.global_position) <= stomp_distance \
			and has_clear_line(target.global_position):
		start_attack(facing)
		return Vector2.ZERO
	return approach(target.global_position) * speed


func _launch_projectile() -> void:
	var wave := Shockwave.new()
	wave.data = attack.data
	wave.target_group = target_group
	wave.position = position
	get_parent().add_child(wave)
