extends ActorView
## Kleiner Golem mit seiner Hauptwaffe, dessen glühender Kern den Raum beleuchtet.

const HEAD_FRONT := preload("res://assets/golem_head_front.png")
const HEAD_BACK := preload("res://assets/golem_head_back.png")
const BODY_FRONT := preload("res://assets/golem_body_front.png")
const BODY_BACK := preload("res://assets/golem_body_back.png")
const FIST := preload("res://assets/golem_fist.png")
const FOOT := preload("res://assets/golem_foot.png")

## Abstand der Waffenhand vom Körper beim Schlag. Mit der Klinge endet er an
## der Reichweite des Angriffs.
const SWING_DISTANCE := 11.0
## Beim Stich fährt die Hand von hinten nach vorn.
const THRUST_BACK := 2.0
const THRUST_DISTANCE := 20.0
## So weit zieht die andere Hand die Bogensehne zurück.
const DRAW_LENGTH := 8.0
## So weit vor dem Körper trägt er Bogen und Armbrust.
const HOLD_AHEAD := Vector2(9, 6)
## Ab diesem Anteil der Erholung liegt der nächste Bolzen auf der Armbrust.
const RELOADED := 0.8
## So weit holt die Waffe über den Trefferbogen hinaus aus.
const SWING_BACK := 0.5
## Neigung der geschulterten Waffe nach hinten.
const CARRY_LEAN := 0.75
const CARRY_SPEED := 14.0
## Ab diesem seitlichen Anteil der Blickrichtung zeigt eine Körperseite zu uns.
const SIDEWAYS := 0.4

const LAMP_ENERGY := 1.4
const COLLAPSE_TIME := 0.5
const BLINK_EVERY := 3.2

## Deckkraft der Nachbilder bei Rolle und Rennen, das nächste zuerst.
const GHOSTS: Array[float] = [0.45, 0.1]
## So viele Sekunden liegen die Nachbilder auseinander.
const GHOST_DELAY := 0.045
## So schnell verblassen sie danach.
const GHOST_FADE := 0.15
## So lange läuft der Ring, wenn eine Stufe geladen ist oder ausgelöst wird.
const PULSE_TIME := 0.35

const WARP := preload("res://actors/player/warp.gdshader")
const WARP_GLOW := preload("res://actors/player/warp_glow.gdshader")
const SPARKS := 140
## Anteil des Teleports, in dem sich der Körper auflöst. Im Rest verblassen die
## letzten Funken, zusammen mit SPARK_LIFE ergibt das 1.
const BODY_SHARE := 0.65
## Anteil des Teleports, den ein einzelner Funke unterwegs ist.
const SPARK_LIFE := 0.35
const SPARK_RISE := 30.0
## Heller Stein des Golems, wie in seinen Sprites.
const STONE := Color("f3e4c0")

var _time := 0.0
var _head := Vector2.ZERO
var _body := Vector2.ZERO
var _weapon_angle := -PI / 2.0
## Jeder zweite Schlag kommt von der anderen Seite.
var _swing := 1.0
var _lamp: PointLight2D
var _lamp_on_objects: PointLight2D
var _sparks: Node2D
## Orte der letzten Ticks bei Rolle und Rennen, der neueste zuerst.
var _trail: Array[Vector2] = []
var _ghost_strength := 0.0
## Rest des Rings von 1 bis 0 und seine Größe.
var _pulse := 0.0
var _pulse_reach := 0.0
## Zählt die Schritte, damit jeder beim Rennen nur einmal staubt.
var _steps := 0


func _ready() -> void:
	super()
	# Immer gesetzt, damit der Shader nicht erst beim Teleport übersetzt wird.
	material = _warp_material(WARP)
	_over.material = _warp_material(WARP_GLOW)
	_sparks = Glow.layer(_draw_sparks)
	add_child(_sparks)
	actor.attack_started.connect(func() -> void:
		_swing = 1.0 if _weapon().one_sided else -_swing)
	(actor as Player).dodged.connect(func() -> void:
		Effect.roll_dust(actor.get_parent(), actor.position, Vector2(0, GROUND), actor.facing))
	(actor as Player).stage_reached.connect(_start_pulse.bind(8.0))
	(actor as Player).special_started.connect(_start_pulse.bind(14.0))
	_lamp = Glow.light(Glow.LARGE, Color("ffb765"), LAMP_ENERGY, Glow.GROUND_LAYER)
	_lamp.shadow_enabled = true
	_lamp.shadow_color = Color(0, 0, 0, 0.75)
	_lamp_on_objects = Glow.light(Glow.LARGE, _lamp.color, LAMP_ENERGY, Glow.OBJECT_LAYER)
	add_child(_lamp)
	add_child(_lamp_on_objects)


func _start_pulse(stage: int, reach: float) -> void:
	_pulse = 1.0
	_pulse_reach = 10.0 + reach * stage


func _warp_material(shader: Shader) -> ShaderMaterial:
	var result := ShaderMaterial.new()
	result.shader = shader
	return result


func _animate(delta: float) -> void:
	_time += delta
	var player := actor as Player
	var gone := player.warp_amount()
	for layer: CanvasItem in [self, _over]:
		var shader := layer.material as ShaderMaterial
		shader.set_shader_parameter("gone", minf(1.0, gone / BODY_SHARE))
		shader.set_shader_parameter("glow", player.warp_color)
	_sparks.queue_redraw()
	if player.is_dead():
		scatter = move_toward(scatter, 0.6, delta / COLLAPSE_TIME)
	var lamp := LAMP_ENERGY * (1.0 + 0.04 * sin(_time * 5.0) + 0.03 * sin(_time * 13.0))
	_lamp.energy = lamp * (1.0 - scatter * 1.4) * (1.0 - gone)
	_lamp_on_objects.energy = _lamp.energy
	_body = Vector2(0, -1 + bob())
	_head = Vector2(0, -11 + bob() + roundf(sin(_time * 2.5) * 0.6))
	if player.is_dodging():
		# Zusammengekugelt.
		_body = Vector2(0, 0)
		_head = Vector2(0, -3)
	_kick_up_dust()
	_aim_weapon(delta)
	_pulse = maxf(0.0, _pulse - delta / PULSE_TIME)
	_ghost_strength = 1.0 if player.is_dodging() or player.is_sprinting() or player.is_rushing() \
		else maxf(0.0, _ghost_strength - delta / GHOST_FADE)


## Beim Rennen staubt es, sobald ein Fuß aufsetzt.
func _kick_up_dust() -> void:
	var steps := floori(_walk / PI)
	if steps == _steps:
		return
	_steps = steps
	if (actor as Player).is_sprinting() and steps > 0:
		# Der Fuß, der bis eben in der Luft war, siehe [method step].
		var foot := beside(1.0 if steps % 2 else -1.0, 3.0) + Vector2(0, GROUND)
		Effect.step_dust(actor.get_parent(), actor.position, foot, actor.velocity.normalized())


func _physics_process(_delta: float) -> void:
	if _ghost_strength <= 0.0:
		_trail.clear()
		return
	_trail.push_front(actor.global_position)
	var needed := ceili(GHOST_DELAY * GHOSTS.size() * Engine.physics_ticks_per_second) + 2
	if _trail.size() > needed:
		_trail.resize(needed)


## Wo die Figur vor [param age] Sekunden war, relativ zu der Stelle, an der sie
## gerade gezeichnet wird. Die liegt durch die Interpolation bis zu einen Tick zurück.
func _trail_offset(age: float) -> Vector2:
	var lag := 1.0 - Engine.get_physics_interpolation_fraction()
	return (_trail_at(lag + age * Engine.physics_ticks_per_second) - _trail_at(lag)).round()


func _trail_at(ticks_ago: float) -> Vector2:
	var newer := mini(floori(ticks_ago), _trail.size() - 1)
	var older := mini(newer + 1, _trail.size() - 1)
	return _trail[newer].lerp(_trail[older], ticks_ago - floorf(ticks_ago))


func _weapon() -> WeaponData:
	return (actor as Player).weapon


func _aim_weapon(delta: float) -> void:
	var attack := actor.attack
	var middle := attack.direction.angle()
	var swings := _weapon().style == WeaponData.Style.SWING
	# Stich und Schuss zeigen die ganze Zeit geradeaus.
	var half := _swing_half() if swings else 0.0
	var back := SWING_BACK if swings else 0.0
	match attack.phase:
		AttackRunner.Phase.WINDUP:
			_weapon_angle = middle - (half + back * attack.progress()) * _swing
		AttackRunner.Phase.ACTIVE:
			_weapon_angle = middle + lerpf(-half, half, attack.progress()) * _swing
		AttackRunner.Phase.RECOVERY when attack.progress() < 0.5:
			_weapon_angle = middle + (half + back * attack.progress()) * _swing
		_:
			_weapon_angle = lerp_angle(
				_weapon_angle, _carry_angle(_weapon_side()), 1.0 - exp(-CARRY_SPEED * delta))


func _swing_half() -> float:
	var data := actor.attack.data if actor.attack.is_running() else actor.attack_data
	return deg_to_rad(data.arc_degrees) / 2.0


## Hand, die gerade zuschlägt: rechts (1), bei zwei Waffen abwechselnd.
func _weapon_side() -> float:
	return _swing if _weapon().paired else 1.0


## Geschultert: Die Klinge zeigt nach oben und lehnt sich gegen die Laufrichtung.
func _carry_angle(side: float) -> float:
	if (actor as Player).is_dodging():
		return (-actor.facing).angle()
	# Kurze Klingen wären geschultert hinter dem Körper verborgen.
	if _weapon().style == WeaponData.Style.SHOT or _weapon().paired:
		return actor.facing.angle()
	var lean := -actor.facing.x
	if absf(actor.facing.y) > 0.4:
		# Zur Seite der Waffenhand, sonst verschwindet die Klinge hinter dem Kopf.
		lean = 0.6 * signf(beside(side, 1).x)
	return -PI / 2.0 + clampf(lean * 1.4, -1.0, 1.0) * CARRY_LEAN + sin(_walk) * 0.12


func _draw_parts() -> void:
	var player := actor as Player
	if not _trail.is_empty() and not player.is_dead():
		# Das blasseste zuerst, damit die näheren darüber liegen.
		for i in range(GHOSTS.size() - 1, -1, -1):
			draw_set_transform(_trail_offset(GHOST_DELAY * (i + 1)))
			_draw_figure(Color(1, 1, 1, GHOSTS[i] * _ghost_strength))
		draw_set_transform(Vector2.ZERO)
	var blink := player.is_recovering_from_hurt() and Time.get_ticks_msec() / 70 % 2 == 0
	_draw_figure(Color(1, 1, 1, 0.35 if blink else 1.0))


func _draw_figure(tint: Color) -> void:
	var player := actor as Player
	if not player.is_dodging():
		draw_part(FOOT, Vector2(-3, 4) + step(-1), tint)
		draw_part(FOOT, Vector2(3, 4) + step(1), tint)
	_draw_hands(false, tint)
	draw_part(BODY_FRONT if shows_face() else BODY_BACK, _body, tint)
	draw_part(HEAD_FRONT if shows_face() else HEAD_BACK, _head, tint)
	_draw_hands(true, tint)


## Alles in den Händen, was vor oder hinter dem Körper liegt. Die Hände kommen
## zuletzt, damit sie die Waffen immer umfassen.
func _draw_hands(in_front: bool, tint: Color) -> void:
	var side := _weapon_side()
	if _is_weapon_in_front() == in_front:
		_draw_weapon(_hand(side), tint)
	if _weapon().paired and _is_hand_in_front(-side) == in_front:
		_draw_second_weapon(_hand(-side), tint)
	for hand: float in [-1.0, 1.0]:
		if _is_hand_in_front(hand) == in_front:
			draw_part(FIST, _hand(hand), tint)


func _is_weapon_in_front() -> bool:
	if actor.attack.is_running():
		return sin(_weapon_angle) > 0.0 if _weapon().style == WeaponData.Style.SWING else shows_face()
	if _weapon().style == WeaponData.Style.SHOT:
		# Hält er vor sich, von hinten verdeckt sie der Körper.
		return shows_face()
	if _weapon().paired:
		return _is_near(_weapon_side())
	# Geschultert: von hinten sichtbar auf dem Rücken, sonst nur vor dem Körper,
	# wenn die rechte Seite zu uns zeigt.
	return not shows_face() or actor.facing.x > SIDEWAYS


func _is_hand_in_front(side: float) -> bool:
	if side == _weapon_side():
		if _is_weapon_in_front():
			return true
		if actor.attack.is_running():
			return _hand(side).y >= 0.0
	elif _is_drawing_bow() or _is_reloading():
		return _hand(side).y >= 0.0
	return _is_near(side)


## Ob die Hand auf unserer Seite des Körpers ist. Hängt nur von der Blickrichtung
## ab, damit sie beim Auf und Ab des Laufens nicht die Ebene wechselt.
func _is_near(side: float) -> bool:
	return actor.facing.x * side > -SIDEWAYS


func _draw_weapon(hand: Vector2, tint: Color) -> void:
	var player := actor as Player
	if player.is_weapon_away():
		return
	var own := player.special.weapon_frame(_weapon_angle) if player.special else null
	draw_part(own if own else _weapon().frame(_weapon_angle), hand, tint)
	if _is_drawing_bow() or _has_bolt():
		# Beim Bogen liegt der Pfeil mit dem Ende in der ziehenden Hand.
		var arrow := _hand(-1) + actor.attack.direction * 8.0 if _is_drawing_bow() \
			else hand + Vector2.from_angle(_weapon_angle) * 6.0
		PixelArt.draw_cell(self, Projectile.ARROW, WeaponData.STEPS, posmod(
			roundi(_weapon_angle / TAU * WeaponData.STEPS), WeaponData.STEPS), arrow, tint)


func _draw_second_weapon(hand: Vector2, tint: Color) -> void:
	draw_part(_weapon().frame(_carry_angle(-_weapon_side())), hand, tint)


func _is_drawing_bow() -> bool:
	return _weapon().style == WeaponData.Style.SHOT and not _weapon().preloaded \
		and actor.attack.phase == AttackRunner.Phase.WINDUP


func _has_bolt() -> bool:
	var attack := actor.attack
	return _weapon().preloaded and attack.phase != AttackRunner.Phase.ACTIVE \
		and (attack.phase != AttackRunner.Phase.RECOVERY or attack.progress() > RELOADED)


## Die freie Hand spannt die Sehne der Armbrust nach dem Schuss.
func _is_reloading() -> bool:
	return _weapon().preloaded and actor.attack.phase == AttackRunner.Phase.RECOVERY


func _hand(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 8.0) + Vector2(0, bob() - step(side).y * 0.5)
	if (actor as Player).is_dodging():
		return rest * 0.5
	if side > 0 and _weapon().style == WeaponData.Style.SHOT and shows_face():
		rest = actor.facing * HOLD_AHEAD + Vector2(0, 2 + bob())
	if not attack.is_running():
		return rest
	if side != _weapon_side():
		if _is_reloading():
			var pull := smoothstep(0.3, RELOADED, attack.progress())
			return _hand(1) + attack.direction * lerpf(5.0, -5.0, pull) if pull < 1.0 else rest
		if not _is_drawing_bow():
			return rest
		return attack.direction * (SWING_DISTANCE - 3.0 - DRAW_LENGTH * attack.progress())
	var thrusts := _weapon().style == WeaponData.Style.THRUST
	var ahead := Vector2.from_angle(_weapon_angle)
	var from := ahead * (THRUST_BACK if thrusts else SWING_DISTANCE)
	var to := ahead * (THRUST_DISTANCE if thrusts else SWING_DISTANCE)
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(from, attack.progress())
		AttackRunner.Phase.ACTIVE: return from.lerp(to, minf(1.0, attack.progress() * 2.0))
	return to.lerp(rest, smoothstep(0.4, 1.0, attack.progress()))


func _draw_under(canvas: Node2D) -> void:
	var gone := (actor as Player).warp_amount() / BODY_SHARE
	if gone < 1.0:
		draw_shadow(canvas, 8 * (1.0 - gone))


func _draw_over(canvas: Node2D) -> void:
	_draw_slash(canvas)
	if _pulse > 0.0:
		var ring := circle(_pulse_reach * (1.0 - _pulse * _pulse) + 4.0, Vector2(0, -4))
		ring.append(ring[0])
		canvas.draw_polyline(ring, Color(Glow.GOLD_BRIGHT, _pulse), 2.0)
	if (actor as Player).is_stunned() and not actor.is_dead():
		draw_stars(canvas, -21.0, _time)
	if actor.is_dead() or not shows_face():
		return
	var look := roundf(actor.facing.x * 2.0)
	var closed := fmod(_time, BLINK_EVERY) < 0.12 or (actor as Player).is_dodging() \
		or (actor as Player).is_stunned()
	for x: float in [-3.0, 1.0]:
		var eye := _head + Vector2(x + look, -1 + roundf(actor.facing.y * 0.6))
		if closed:
			canvas.draw_rect(Rect2(eye + Vector2(0, 1), Vector2(2, 1)), Glow.GOLD)
		else:
			canvas.draw_rect(Rect2(eye, Vector2(2, 3)), Glow.GOLD_BRIGHT)
	if not (actor as Player).is_dodging():
		canvas.draw_rect(Rect2(_body + Vector2(-2, -2), Vector2(4, 4)), Glow.GOLD)
		canvas.draw_rect(Rect2(_body + Vector2(-1, -1), Vector2(2, 2)), Glow.GOLD_BRIGHT)


## Pixel lösen sich dort, wo der Körper gerade zerfällt, steigen auf und verblassen.
## Beim Erscheinen umgekehrt.
func _draw_sparks(canvas: Node2D) -> void:
	var player := actor as Player
	var gone := player.warp_amount()
	if gone <= 0.0 or gone >= 1.0:
		return
	for i in SPARKS:
		var height := float(i) / SPARKS
		# Passt zu TOP, BOTTOM und EDGE im Shader.
		var age := (gone - BODY_SHARE * lerpf(0.2, 1.0, height)) / SPARK_LIFE
		if age <= 0.0 or age >= 1.0:
			continue
		# Feste Streuung je Funke, ohne sichtbares Muster.
		var spread := fposmod(sin(i * 12.9898) * 43758.5453, 1.0)
		var speed := lerpf(0.5, 1.4, fposmod(sin(i * 78.233) * 43758.5453, 1.0))
		var at := Vector2(lerpf(-8.0, 8.0, spread), lerpf(-20.0, 7.0, height))
		at.y -= SPARK_RISE * speed * age
		# Stein und Glut des Golems.
		var tint := Glow.GOLD if i % 4 == 1 else STONE
		canvas.draw_rect(Rect2(at.round(), Vector2.ONE * (1 if i % 3 else 2)),
			Color(tint, 1.0 - age * age))


func _draw_slash(canvas: Node2D) -> void:
	var attack := actor.attack
	if attack.phase != AttackRunner.Phase.ACTIVE and attack.phase != AttackRunner.Phase.RECOVERY \
			or attack.data.is_ranged():
		return
	var fade := 1.0
	var swept := attack.progress()
	if attack.phase == AttackRunner.Phase.RECOVERY:
		fade = 1.0 - attack.progress() * 2.0
		swept = 1.0
	if fade <= 0.0:
		return
	if _weapon().style == WeaponData.Style.THRUST:
		_draw_streak(canvas, 10.0 * fade, Color(Glow.GOLD, 0.6 * fade))
		_draw_streak(canvas, 4.0 * fade, Color(Glow.GOLD_BRIGHT, fade))
		return
	var start := attack.direction.angle() - _swing_half() * _swing
	var turn := 2.0 * _swing_half() * _swing * maxf(swept, 0.2)
	_draw_crescent(canvas, start, turn, attack.data.reach, 13.0 * fade, Color(Glow.GOLD, 0.6 * fade))
	_draw_crescent(canvas, start, turn, attack.data.reach, 5.0 * fade, Color(Glow.GOLD_BRIGHT, fade))


## Sichel, die zur Klinge hin breiter und kräftiger wird.
func _draw_crescent(canvas: Node2D, start: float, turn: float, radius: float,
		width: float, tint: Color) -> void:
	var parts := maxi(14, ceili(absf(turn) / 0.15))
	for i in parts:
		var from := float(i) / parts
		var to := float(i + 1) / parts
		var a := Vector2.from_angle(start + turn * from)
		var b := Vector2.from_angle(start + turn * to)
		canvas.draw_primitive(
			PackedVector2Array([a * radius, b * radius, b * (radius - width * to), a * (radius - width * from)]),
			PackedColorArray([Color(tint, tint.a * from), Color(tint, tint.a * to),
				Color(tint, tint.a * to), Color(tint, tint.a * from)]),
			PackedVector2Array())


## Spur eines Stichs, zur Spitze hin breiter und kräftiger.
func _draw_streak(canvas: Node2D, width: float, tint: Color) -> void:
	var ahead := actor.attack.direction
	var side := ahead.orthogonal() * width / 2.0
	var reach := actor.attack.data.reach
	var neck := ahead * (reach - 8.0)
	var clear := Color(tint, 0.0)
	canvas.draw_primitive(PackedVector2Array([ahead * 14.0, neck + side, ahead * reach, neck - side]),
		PackedColorArray([clear, tint, tint, tint]), PackedVector2Array())
