class_name EnemyView
extends ActorView

const WARNING := Color("ff5d5d")


func _draw() -> void:
	var enemy := actor as Enemy
	if enemy.is_dead():
		draw_body(Color(body_color(), enemy.corpse_ratio()), 0.6)
		return
	var tint := body_color()
	var squash := 1.0
	match enemy.attack.phase:
		AttackRunner.Phase.WINDUP:
			draw_warning()
			squash = 1.0 + 0.2 * enemy.attack.progress()
		AttackRunner.Phase.ACTIVE:
			draw_strike()
			squash = 0.8
		AttackRunner.Phase.RECOVERY:
			tint = tint.darkened(0.25)
	draw_body(tint, squash)
	for i in enemy.max_health:
		var pip := Color("ff8a8a") if i < enemy.health else Color(0, 0, 0, 0.4)
		draw_rect(Rect2(i * 5 - enemy.max_health * 2.5, -22, 4, 2), pip)


## Die volle Fläche zeigt wo, die wachsende Füllung zeigt wann.
func draw_warning() -> void:
	var attack := actor.attack
	draw_sector(attack.data.reach, Color(WARNING, 0.22))
	draw_sector(attack.data.reach * attack.progress(), Color(WARNING, 0.4))


func draw_strike() -> void:
	draw_sector(actor.attack.data.reach, Color(1, 0.9, 0.8, 0.9))
