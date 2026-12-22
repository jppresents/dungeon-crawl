extends EnemyView
## Schildträger: Steinwächter hinter einer Torplatte. Die türkise Rune leuchtet,
## solange der Schild schützt.

const BODY := preload("res://assets/bearer_body.png")
const HEAD_FRONT := preload("res://assets/bearer_head_front.png")
const HEAD_BACK := preload("res://assets/bearer_head_back.png")
const FIST := preload("res://assets/bearer_fist.png")
const FOOT := preload("res://assets/bearer_foot.png")
const SHIELD_FRONT := preload("res://assets/bearer_shield_front.png")
const SHIELD_BACK := preload("res://assets/bearer_shield_back.png")
const SHIELD_SIDE := preload("res://assets/bearer_shield_side.png")


func _draw_parts() -> void:
	var shield_behind := _shield().y < 0
	draw_part(FOOT, Vector2(-5, 4) + step(-1))
	draw_part(FOOT, Vector2(5, 4) + step(1))
	if shield_behind:
		_draw_shield()
	if not shows_face():
		draw_part(HEAD_BACK, _head())
	draw_part(BODY, Vector2(0, -4 + bob()))
	draw_part(FIST, beside(1, 11) + Vector2(0, bob()))
	if shows_face():
		draw_part(HEAD_FRONT, _head())
	if not shield_behind:
		_draw_shield()


func _draw_shield() -> void:
	var texture := SHIELD_SIDE
	if absf(actor.facing.y) > 0.45:
		texture = SHIELD_FRONT if actor.facing.y > 0 else SHIELD_BACK
	draw_part(texture, _shield() + Vector2(0, -4))


func _head() -> Vector2:
	return Vector2(roundf(actor.facing.x * 2.0), -12 + bob())


func _shield() -> Vector2:
	var forward := 11.0
	var drop := 0.0
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: forward -= 6.0 * actor.attack.progress()
		AttackRunner.Phase.ACTIVE: forward = 20.0
		AttackRunner.Phase.RECOVERY: drop = 1.0 - ease(actor.attack.progress(), 4.0)
	# Beim Erholen hängt er zur Seite und gibt den Körper frei.
	var at := actor.facing * Vector2(forward, forward * 0.6) * (1.0 - 0.6 * drop)
	return (at + beside(-1, 13.0 * drop) + Vector2(0, 4.0 * drop + bob())).round()


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		canvas.draw_rect(Rect2(_head() + Vector2(-3, 0), Vector2(6, 2)), eye_color())
	if not (actor as ShieldBearer).has_shield_up() or actor.facing.y < -0.45:
		return
	var rune := _shield() + Vector2(0, -5)
	var width := 4.0 if actor.facing.y > 0.45 else 1.0
	canvas.draw_rect(Rect2((rune - Vector2(width / 2.0, 3)).round(), Vector2(width, 6)), Glow.RUNE)
