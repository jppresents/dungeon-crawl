extends ActorView
## Kleiner Golem, dessen glühender Kern den Raum beleuchtet.

const HEAD_FRONT := preload("res://assets/golem_head_front.png")
const HEAD_BACK := preload("res://assets/golem_head_back.png")
const BODY_FRONT := preload("res://assets/golem_body_front.png")
const BODY_BACK := preload("res://assets/golem_body_back.png")
const FIST := preload("res://assets/golem_fist.png")
const FOOT := preload("res://assets/golem_foot.png")

const LAMP_ENERGY := 1.4
const COLLAPSE_TIME := 0.5
const BLINK_EVERY := 3.2

var _time := 0.0
var _head := Vector2.ZERO
var _body := Vector2.ZERO
var _lamp: PointLight2D
var _lamp_on_objects: PointLight2D


func _ready() -> void:
	super()
	_lamp = Glow.light(Glow.LARGE, Color("ffb765"), LAMP_ENERGY, Glow.GROUND_LAYER)
	_lamp.shadow_enabled = true
	_lamp.shadow_color = Color(0, 0, 0, 0.75)
	_lamp_on_objects = Glow.light(Glow.LARGE, _lamp.color, LAMP_ENERGY, Glow.OBJECT_LAYER)
	add_child(_lamp)
	add_child(_lamp_on_objects)


func _animate(delta: float) -> void:
	_time += delta
	var player := actor as Player
	if player.is_dead():
		scatter = move_toward(scatter, 0.6, delta / COLLAPSE_TIME)
	var lamp := LAMP_ENERGY * (1.0 + 0.04 * sin(_time * 5.0) + 0.03 * sin(_time * 13.0))
	_lamp.energy = lamp * (1.0 - scatter * 1.4)
	_lamp_on_objects.energy = _lamp.energy
	_body = Vector2(0, -1 + bob())
	_head = Vector2(0, -11 + bob() + roundf(sin(_time * 2.5) * 0.6))
	if player.is_dodging():
		# Zusammengekugelt.
		_body = Vector2(0, 0)
		_head = Vector2(0, -3)


func _draw_parts() -> void:
	var player := actor as Player
	var blink := player.is_recovering_from_hurt() and Time.get_ticks_msec() / 70 % 2 == 0
	var tint := Color(1, 1, 1, 0.35 if blink else 1.0)
	if not player.is_dodging():
		draw_part(FOOT, Vector2(-3, 4) + step(-1), tint)
		draw_part(FOOT, Vector2(3, 4) + step(1), tint)
	var left := _fist(-1)
	var right := _fist(1)
	for fist: Vector2 in [left, right]:
		if fist.y < 0:
			draw_part(FIST, fist, tint)
	draw_part(BODY_FRONT if shows_face() else BODY_BACK, _body, tint)
	draw_part(HEAD_FRONT if shows_face() else HEAD_BACK, _head, tint)
	for fist: Vector2 in [left, right]:
		if fist.y >= 0:
			draw_part(FIST, fist, tint)


## Die rechte Faust löst sich beim Angriff und schwingt durch den Trefferbogen.
func _fist(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 8.0) + Vector2(0, bob() - step(side).y * 0.5)
	if (actor as Player).is_dodging():
		return rest * 0.5
	if side < 0 or not attack.is_running():
		return rest
	var half := deg_to_rad(attack.data.arc_degrees) / 2.0
	var middle := attack.direction.angle()
	var from := Vector2.from_angle(middle + half)
	var to := Vector2.from_angle(middle - half) * (attack.data.reach - 9.0)
	match attack.phase:
		AttackRunner.Phase.WINDUP:
			return rest.lerp(from * 14.0, attack.progress())
		AttackRunner.Phase.ACTIVE:
			var angle := lerpf(middle + half, middle - half, attack.progress())
			return Vector2.from_angle(angle) * (attack.data.reach - 9.0)
	return to.lerp(rest, ease(attack.progress(), 0.4))


func _draw_under(canvas: Node2D) -> void:
	draw_shadow(canvas, 8)
	if (actor as Player).is_dodging():
		for i in range(4, 0, -1):
			canvas.draw_circle((-actor.facing * i * 9.0).round(), 7 - i, Color(Glow.GOLD, 0.5 / i))


func _draw_over(canvas: Node2D) -> void:
	_draw_slash(canvas)
	if actor.is_dead() or not shows_face():
		return
	var look := roundf(actor.facing.x * 2.0)
	var closed := fmod(_time, BLINK_EVERY) < 0.12 or (actor as Player).is_dodging()
	for x: float in [-3.0, 1.0]:
		var eye := _head + Vector2(x + look, -1 + roundf(actor.facing.y * 0.6))
		if closed:
			canvas.draw_rect(Rect2(eye + Vector2(0, 1), Vector2(2, 1)), Glow.GOLD)
		else:
			canvas.draw_rect(Rect2(eye, Vector2(2, 3)), Glow.GOLD_BRIGHT)
	if not (actor as Player).is_dodging():
		canvas.draw_rect(Rect2(_body + Vector2(-2, -2), Vector2(4, 4)), Glow.GOLD)
		canvas.draw_rect(Rect2(_body + Vector2(-1, -1), Vector2(2, 2)), Glow.GOLD_BRIGHT)


func _draw_slash(canvas: Node2D) -> void:
	var attack := actor.attack
	if attack.phase != AttackRunner.Phase.ACTIVE and attack.phase != AttackRunner.Phase.RECOVERY:
		return
	var fade := 1.0
	var swept := attack.progress()
	if attack.phase == AttackRunner.Phase.RECOVERY:
		fade = 1.0 - attack.progress() * 2.0
		swept = 1.0
	if fade <= 0.0:
		return
	var half := deg_to_rad(attack.data.arc_degrees) / 2.0
	var start := attack.direction.angle() + half
	var end := start - 2.0 * half * maxf(swept, 0.35)
	canvas.draw_arc(Vector2.ZERO, attack.data.reach - 5, end, start, 20,
		Color(Glow.GOLD, fade * 0.7), 8.0 * fade + 1.0)
	canvas.draw_arc(Vector2.ZERO, attack.data.reach - 3, end, start, 20,
		Color(Glow.GOLD_BRIGHT, fade), 3.0 * fade + 1.0)
