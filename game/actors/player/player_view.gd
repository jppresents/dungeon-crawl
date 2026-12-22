extends ActorView


func _draw() -> void:
	var player := actor as Player
	if player.is_dead():
		draw_body(Color(color, 0.35), 0.5)
		return
	if player.is_dodging():
		for i in range(3, 0, -1):
			draw_circle(-player.facing * i * 9.0, 6, Color(color, 0.4 / i))
		draw_body(Color(color, 0.6), 0.75)
		return
	var blink := player.is_recovering_from_hurt() and Time.get_ticks_msec() / 70 % 2 == 0
	draw_body(Color(body_color(), 0.35 if blink else 1.0))
	_draw_slash(player.attack)


func _draw_slash(attack: AttackRunner) -> void:
	var fade := 0.0
	match attack.phase:
		AttackRunner.Phase.ACTIVE: fade = 1.0
		AttackRunner.Phase.RECOVERY: fade = 1.0 - attack.progress() * 2.0
	if fade <= 0.0:
		return
	var half := deg_to_rad(attack.data.arc_degrees) / 2.0
	var middle := attack.direction.angle()
	draw_arc(Vector2.ZERO, attack.data.reach - 4, middle - half, middle + half, 16,
		Color(1, 1, 1, fade), 7.0 * fade + 1.0)
