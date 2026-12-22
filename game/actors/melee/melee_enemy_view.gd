extends EnemyView
## Steinwächter mit großen Fäusten, die er zum Schlag über den Kopf hebt.

const PARTS: Array[String] = ["head_front", "head_back", "body", "fist", "foot"]

@onready var _head_front := sprite("head_front")
@onready var _head_back := sprite("head_back")
@onready var _torso := sprite("body")
@onready var _fist_sprite := sprite("fist")
@onready var _foot := sprite("foot")


static func sprite(part: String) -> Texture2D:
	return load("res://assets/guardian_%s.png" % part)


func _draw_parts() -> void:
	draw_part(_foot, Vector2(-5, 4) * size + step(-1))
	draw_part(_foot, Vector2(5, 4) * size + step(1))
	var fists: Array[Vector2] = [_fist(-1), _fist(1)]
	var raised := actor.attack.phase == AttackRunner.Phase.WINDUP
	for fist in fists:
		if fist.y < 0 and not raised:
			draw_part(_fist_sprite, fist)
	if not shows_face():
		draw_part(_head_back, _head())
	draw_part(_torso, Vector2(0, -4 * size + bob()))
	if shows_face():
		draw_part(_head_front, _head())
	for fist in fists:
		if fist.y >= 0 or raised:
			draw_part(_fist_sprite, fist)


func _head() -> Vector2:
	return Vector2(roundf(actor.facing.x * 2.0 * size), -12 * size + bob())


func _fist(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 12.0 * size) + Vector2(0, bob())
	var raised := Vector2(side * 8.0, -19) * size
	var down := attack.direction * (attack.data.reach - 8.0 * size - 4.0 if attack.data else 0.0) \
		+ attack.direction.rotated(PI / 2.0) * side * 6.0 * size
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(raised, ease(attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return raised.lerp(down, minf(1.0, attack.progress() * 2.0))
		AttackRunner.Phase.RECOVERY: return down.lerp(rest, ease(attack.progress(), 2.0))
	return rest


func draw_eyes(canvas: Node2D) -> void:
	if shows_face():
		canvas.draw_rect(Rect2((_head() + Vector2(roundf(actor.facing.x) - 3, 0)).round(), Vector2(6, 2)),
			eye_color())
