extends ActorView
## Kleiner Golem mit großem Schwert, dessen glühender Kern den Raum beleuchtet.

const HEAD_FRONT := preload("res://assets/golem_head_front.png")
const HEAD_BACK := preload("res://assets/golem_head_back.png")
const BODY_FRONT := preload("res://assets/golem_body_front.png")
const BODY_BACK := preload("res://assets/golem_body_back.png")
const FIST := preload("res://assets/golem_fist.png")
const FOOT := preload("res://assets/golem_foot.png")

const SWORD := preload("res://assets/sword.png")

const SWORD_STEPS := 32
const SWORD_CELL := 56
## Abstand der Schwerthand vom Körper beim Schlag. Mit der Klinge endet er an
## der Reichweite des Angriffs.
const SWING_DISTANCE := 11.0
## So weit holt das Schwert über den Trefferbogen hinaus aus.
const SWING_BACK := 0.5
## Neigung des geschulterten Schwerts nach hinten.
const CARRY_LEAN := 0.75
const CARRY_SPEED := 14.0

const LAMP_ENERGY := 1.4
## Licht der Mitspieler gegenüber dem eigenen.
const REMOTE_LAMP := 0.7
const COLLAPSE_TIME := 0.5
const BLINK_EVERY := 3.2

const WARP := preload("res://actors/player/warp.gdshader")
const WARP_GLOW := preload("res://actors/player/warp_glow.gdshader")
const SPARKS := 140
## Anteil des Teleports, in dem sich der Körper auflöst. Im Rest verblassen die
## letzten Funken, zusammen mit SPARK_LIFE ergibt das 1.
const BODY_SHARE := 0.65
## Anteil des Teleports, den ein einzelner Funke unterwegs ist.
const SPARK_LIFE := 0.35
const SPARK_RISE := 30.0
const REVIVE_CENTER := Vector2(0, 2)
## Heller Stein des Golems, wie in seinen Sprites.
const STONE := Color("f3e4c0")

var _time := 0.0
var _head := Vector2.ZERO
var _body := Vector2.ZERO
var _sword_angle := -PI / 2.0
## Jeder zweite Schlag kommt von der anderen Seite.
var _swing := 1.0
var _sword_frames: Array[AtlasTexture] = []
var _lamp: PointLight2D
var _lamp_on_objects: PointLight2D
var _sparks: Node2D


func _ready() -> void:
	super()
	for i in SWORD_STEPS:
		var frame := AtlasTexture.new()
		frame.atlas = SWORD
		frame.region = Rect2(i * SWORD_CELL, 0, SWORD_CELL, SWORD_CELL)
		_sword_frames.append(frame)
	# Immer gesetzt, damit der Shader nicht erst beim Teleport übersetzt wird.
	material = _warp_material(WARP)
	_over.material = _warp_material(WARP_GLOW)
	_sparks = Glow.layer(_draw_sparks)
	add_child(_sparks)
	actor.attack_started.connect(func() -> void: _swing = -_swing)
	# Ohne Schatten schiene das große Licht durch die Wände.
	var texture := Glow.SMALL if (actor as Player).is_remote else Glow.LARGE
	_lamp = Glow.light(texture, Color("ffb765"), LAMP_ENERGY, Glow.GROUND_LAYER)
	# Schatten kosten auf dem Handy viel, deshalb wirft sie nur das eigene Licht.
	_lamp.shadow_enabled = not (actor as Player).is_remote
	_lamp.shadow_color = Color(0, 0, 0, 0.75)
	_lamp_on_objects = Glow.light(texture, _lamp.color, LAMP_ENERGY, Glow.OBJECT_LAYER)
	add_child(_lamp)
	add_child(_lamp_on_objects)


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
	scatter = move_toward(scatter, 0.6 if player.is_dead() else 0.0, delta / COLLAPSE_TIME)
	var lamp := LAMP_ENERGY * (1.0 + 0.04 * sin(_time * 5.0) + 0.03 * sin(_time * 13.0))
	if player.is_remote:
		lamp *= REMOTE_LAMP
	_lamp.energy = lamp * (1.0 - scatter * 1.4) * (1.0 - gone)
	_lamp_on_objects.energy = _lamp.energy
	_body = Vector2(0, -1 + bob())
	_head = Vector2(0, -11 + bob() + roundf(sin(_time * 2.5) * 0.6))
	if player.is_dodging():
		# Zusammengekugelt.
		_body = Vector2(0, 0)
		_head = Vector2(0, -3)
	_aim_sword(delta)


func _aim_sword(delta: float) -> void:
	var attack := actor.attack
	var middle := attack.direction.angle()
	var half := _swing_half()
	match attack.phase:
		AttackRunner.Phase.WINDUP:
			_sword_angle = middle - (half + SWING_BACK * attack.progress()) * _swing
		AttackRunner.Phase.ACTIVE:
			_sword_angle = middle + lerpf(-half, half, attack.progress()) * _swing
		AttackRunner.Phase.RECOVERY when attack.progress() < 0.5:
			_sword_angle = middle + (half + SWING_BACK * attack.progress()) * _swing
		_:
			_sword_angle = lerp_angle(_sword_angle, _carry_angle(), 1.0 - exp(-CARRY_SPEED * delta))


func _swing_half() -> float:
	return deg_to_rad(actor.attack_data.arc_degrees) / 2.0


## Geschultert: Die Klinge zeigt nach oben und lehnt sich gegen die Laufrichtung.
func _carry_angle() -> float:
	if (actor as Player).is_dodging():
		return (-actor.facing).angle()
	var lean := -actor.facing.x
	if absf(actor.facing.y) > 0.4:
		# Zur Seite der Schwerthand, sonst verschwindet die Klinge hinter dem Kopf.
		lean = 0.6 * signf(beside(1, 1).x)
	return -PI / 2.0 + clampf(lean * 1.4, -1.0, 1.0) * CARRY_LEAN + sin(_walk) * 0.12


func _draw_parts() -> void:
	var player := actor as Player
	var blink := player.is_recovering_from_hurt() and Time.get_ticks_msec() / 70 % 2 == 0
	var tint := Color(1, 1, 1, 0.35 if blink else 1.0)
	if not player.is_dodging():
		draw_part(FOOT, Vector2(-3, 4) + step(-1), tint)
		draw_part(FOOT, Vector2(3, 4) + step(1), tint)
	var left := _hand(-1)
	var right := _hand(1)
	var sword_in_front := sin(_sword_angle) > 0.0 if actor.attack.is_running() else not shows_face()
	if not sword_in_front:
		_draw_sword(right, tint)
	for hand: Vector2 in [left, right]:
		if hand.y < 0:
			draw_part(FIST, hand, tint)
	draw_part(BODY_FRONT if shows_face() else BODY_BACK, _body, tint)
	draw_part(HEAD_FRONT if shows_face() else HEAD_BACK, _head, tint)
	if sword_in_front:
		_draw_sword(right, tint)
	for hand: Vector2 in [left, right]:
		if hand.y >= 0:
			draw_part(FIST, hand, tint)


func _draw_sword(hand: Vector2, tint: Color) -> void:
	var step_index := posmod(roundi(_sword_angle / TAU * SWORD_STEPS), SWORD_STEPS)
	draw_part(_sword_frames[step_index], hand, tint)


## Die rechte Hand (1) führt das Schwert.
func _hand(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 8.0) + Vector2(0, bob() - step(side).y * 0.5)
	if (actor as Player).is_dodging():
		return rest * 0.5
	if side < 0 or not attack.is_running():
		return rest
	var swinging := Vector2.from_angle(_sword_angle) * SWING_DISTANCE
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(swinging, attack.progress())
		AttackRunner.Phase.ACTIVE: return swinging
	return swinging.lerp(rest, smoothstep(0.4, 1.0, attack.progress()))


func _draw_under(canvas: Node2D) -> void:
	var gone := (actor as Player).warp_amount() / BODY_SHARE
	if gone < 1.0:
		draw_shadow(canvas, 8 * (1.0 - gone))
	if (actor as Player).is_dodging():
		for i in range(4, 0, -1):
			PixelArt.draw_disc(canvas, -actor.facing * i * 9.0, 7 - i, Color((actor as Player).glow, 0.5 / i))


func _draw_over(canvas: Node2D) -> void:
	_draw_slash(canvas)
	var player := actor as Player
	if actor.is_dead() or not shows_face():
		return
	var look := roundf(actor.facing.x * 2.0)
	var closed := fmod(_time, BLINK_EVERY) < 0.12 or player.is_dodging()
	for x: float in [-3.0, 1.0]:
		var eye := _head + Vector2(x + look, -1 + roundf(actor.facing.y * 0.6))
		if closed:
			canvas.draw_rect(Rect2(eye + Vector2(0, 1), Vector2(2, 1)), player.glow)
		else:
			canvas.draw_rect(Rect2(eye, Vector2(2, 3)), player.glow_bright)
	if not player.is_dodging():
		canvas.draw_rect(Rect2(_body + Vector2(-2, -2), Vector2(4, 4)), player.glow)
		canvas.draw_rect(Rect2(_body + Vector2(-1, -1), Vector2(2, 2)), player.glow_bright)


## Pixel lösen sich dort, wo der Körper gerade zerfällt, steigen auf und verblassen.
## Beim Erscheinen umgekehrt.
func _draw_sparks(canvas: Node2D) -> void:
	var player := actor as Player
	var gone := player.warp_amount()
	_draw_status(canvas, player)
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
		var tint := player.glow if i % 4 == 1 else STONE
		canvas.draw_rect(Rect2(at.round(), Vector2.ONE * (1 if i % 3 else 2)),
			Color(tint, 1.0 - age * age))


## Aufwecken und das Leben von Mitspielern. Das eigene steht in der Anzeige.
func _draw_status(canvas: Node2D, player: Player) -> void:
	if player.is_warping():
		return
	if player.is_dead():
		if player.revive_reach <= 0.0:
			return
		canvas.draw_arc(REVIVE_CENTER, player.revive_reach, 0.0, TAU, 32, Color(player.glow, 0.35), 1.0)
		if player.revive_progress > 0.0:
			canvas.draw_arc(REVIVE_CENTER, 15.0, -PI / 2.0,
				-PI / 2.0 + TAU * player.revive_progress, 32, player.glow_bright, 3.0)
	elif player.is_remote and player.health < player.max_health:
		for i in player.max_health:
			canvas.draw_rect(Rect2(roundf(i * 4 - player.max_health * 2.0), -26, 3, 2),
				player.glow if i < player.health else Color(0, 0, 0, 0.5))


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
	var start := attack.direction.angle() - _swing_half() * _swing
	var turn := 2.0 * _swing_half() * _swing * maxf(swept, 0.2)
	_draw_crescent(canvas, start, turn, attack.data.reach, 13.0 * fade, Color((actor as Player).glow, 0.6 * fade))
	_draw_crescent(canvas, start, turn, attack.data.reach, 5.0 * fade, Color((actor as Player).glow_bright, fade))


## Sichel, die zur Klinge hin breiter und kräftiger wird.
func _draw_crescent(canvas: Node2D, start: float, turn: float, radius: float,
		width: float, tint: Color) -> void:
	const PARTS := 14
	for i in PARTS:
		var from := float(i) / PARTS
		var to := float(i + 1) / PARTS
		var a := Vector2.from_angle(start + turn * from)
		var b := Vector2.from_angle(start + turn * to)
		canvas.draw_primitive(
			PackedVector2Array([a * radius, b * radius, b * (radius - width * to), a * (radius - width * from)]),
			PackedColorArray([Color(tint, tint.a * from), Color(tint, tint.a * to),
				Color(tint, tint.a * to), Color(tint, tint.a * from)]),
			PackedVector2Array())
