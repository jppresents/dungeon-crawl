class_name BossView
extends EnemyView
## Baut einen Boss aus dem Körper des einen und dem Kopf eines anderen Zwischenbosses.
## Körper und Kopf bestimmen die Grundform, jede Fähigkeit bringt ihre Teile mit
## (Fäuste, Schild, Klingen, Steine) und zeichnet ihre eigene Warnung.
##
## Alle Maße gelten für eine normale Figur und werden mit [member size] vergrößert.

const MINI := "mini"
const FINAL := "final"
const SCALES: Dictionary[String, float] = {MINI: 1.5, FINAL: 2.0}
const JUMP_HEIGHT := 34.0
const COILS := 2
## Erdhügel über dem grabenden Boss: Ort und wie schnell sie ihm folgen. Von hinten
## nach vorn, die vorderen verdecken die hinteren.
const HILLS: Array[Vector3] = [
	Vector3(-4, -6, 7), Vector3(7, -4, 11), Vector3(-11, -1, 9), Vector3(1, 0, 22),
	Vector3(12, 2, 8), Vector3(-6, 5, 14), Vector3(5, 6, 10)]
const BLADE_ORBIT := Vector2(14, 5)

## Mitte des Rumpfs und Höhe, auf der der Kopf sitzt.
const TORSO: Dictionary[StringName, float] = {
	&"colossus": -4.0, &"thunder": -9.0, &"leaper": -4.0, &"priest": -3.0, &"bombard": -6.0, &"drill": -6.0}
const NECK: Dictionary[StringName, float] = {
	&"colossus": -8.0, &"thunder": -12.0, &"leaper": -8.0, &"priest": -10.0, &"bombard": -13.0, &"drill": -12.0}
## So tief steckt ein Kopf im Rumpf. Was unten schmal zuläuft, muss tiefer sitzen,
## sonst scheint es zu schweben.
const SINK: Dictionary[StringName, float] = {
	&"colossus": 1.0, &"thunder": 4.0, &"leaper": 0.0, &"priest": 6.0, &"bombard": 2.5, &"drill": 1.0, &"geode": 2.0}
## Tiefer würde der Kopf den Kern des Bohrkerns verdecken.
const MAX_SINK_ON_DRILL := 3.0
const FEET: Dictionary[StringName, Array] = {
	&"colossus": [Vector2(-5, 4), Vector2(5, 4)],
	&"thunder": [Vector2(-9, 0), Vector2(9, 0)],
	&"leaper": [Vector2(-5, 4), Vector2(5, 4)],
	&"priest": [],
	&"bombard": [Vector2(-8, 3), Vector2(8, 3), Vector2(0, 5)],
	&"drill": [Vector2(-6, 4), Vector2(6, 4)],
}
## Augen, von der Mitte des Kopfs aus.
const EYES: Dictionary[StringName, Array] = {
	&"thunder": [Rect2(-3.2, -0.6, 2, 1.4), Rect2(1.2, -0.6, 2, 1.4)],
	&"leaper": [Rect2(-4, 0.8, 2.4, 2), Rect2(1.6, 0.8, 2.4, 2)],
	&"priest": [Rect2(-3.4, -2, 2.4, 1.4), Rect2(1, -2, 2.4, 1.4)],
	&"drill": [Rect2(-3.4, 2.7, 2.2, 1.6), Rect2(1.2, 2.7, 2.2, 1.6)],
	&"geode": [Rect2(-6.6, -1, 2, 1.4), Rect2(4.6, -1, 2, 1.4), Rect2(-0.7, -6, 1.4, 12)],
}
const HEADS_ALONE: Array[StringName] = [&"geode"]
## Welche Teile es außer Kopf und Rumpf gibt.
const EXTRAS: Array[String] = [
	"colossus_foot", "colossus_fist", "thunder_foot", "leaper_foot", "leaper_coil", "leaper_shield_front",
	"leaper_shield_back", "leaper_shield_side", "priest_stone", "priest_blade", "bombard_foot",
	"bombard_lens", "drill_foot", "drill_claw_left", "drill_claw_right", "drill_hill_large",
	"drill_hill_small"]

## Bleiben geladen. Beim Zeichnen darf keine Textur freigegeben werden.
static var _textures: Dictionary[String, Texture2D] = {}

var _set := MINI
## Wo die Erdhügel gerade sind, in Weltkoordinaten.
var _hills: Array[Vector2] = []

@onready var boss: Boss = get_parent()


static func texture(part: String) -> Texture2D:
	if part not in _textures:
		_textures[part] = load("res://assets/%s.png" % part)
	return _textures[part]


static func all_sprites() -> Array[Texture2D]:
	for wanted: String in SCALES:
		for part in EXTRAS:
			texture(wanted + "_" + part)
		for id: StringName in TORSO.keys() + HEADS_ALONE:
			texture("%s_%s_head_front" % [wanted, id])
			texture("%s_%s_head_back" % [wanted, id])
			if id in TORSO:
				texture("%s_%s_body" % [wanted, id])
	return _textures.values()


func _ready() -> void:
	_set = FINAL if (get_parent() as Boss).is_final else MINI
	size = SCALES[_set]
	shadow_width = 14.0
	super()
	# Der Balken steht über dem Kopf, egal wie hoch Körper und Kopf zusammen sind.
	var head_height := _head_texture(true).get_height() / size
	bar_height = GROUND - NECK[boss.body.id] - _sink() + head_height + (7.0 if _has_springs() else 3.0)


func _animate(delta: float) -> void:
	super(delta)
	if not boss.is_using(&"burrow"):
		_hills.clear()
		return
	for i in HILLS.size():
		var goal := actor.global_position + Vector2(HILLS[i].x, HILLS[i].y + 2.0) * size
		if i >= _hills.size():
			_hills.append(goal)
		_hills[i] = _hills[i].lerp(goal, 1.0 - exp(-HILLS[i].z * delta))


## Jeder Hügel hebt und senkt sich für sich. Kurz vor dem Ausbruch beben alle.
func _draw_hills() -> void:
	var is_shaking := _burrow().is_settled(boss)
	for i in _hills.size():
		var heave := sin(_age * (30.0 if is_shaking else 9.0) + i * 2.1)
		var shake := roundf(sin(_age * 55.0 + i) * size) if is_shaking else 0.0
		draw_part(_part_texture("drill_hill_large" if heave > -0.2 else "drill_hill_small"),
			_hills[i] - actor.global_position + Vector2(shake, -maxf(heave, 0.0) * size))


func _part_texture(part: String) -> Texture2D:
	return texture(_set + "_" + part)


func _head_texture(front: bool) -> Texture2D:
	return _part_texture("%s_head_%s" % [boss.head.id, "front" if front else "back"])


func _has_springs() -> bool:
	return boss.head.id == &"leaper"


## Punkt auf der Figur in Maßen einer normalen Figur.
func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * size + Vector2(0, _lift())


func _winding(id: StringName) -> float:
	return actor.attack.progress() \
		if boss.is_using(id) and actor.attack.phase == AttackRunner.Phase.WINDUP else 0.0


func _is_striking(id: StringName) -> bool:
	return boss.is_using(id) and actor.attack.phase == AttackRunner.Phase.ACTIVE


func _draw_parts() -> void:
	if boss.is_using(&"burrow") and boss.is_hidden():
		_draw_hills()
		return
	var id := boss.body.id
	var feet := FEET[id]
	for i in feet.size():
		var side := -1.0 if i % 2 == 0 else 1.0
		var raised := Vector2(0, -8.0 * size * _winding(&"wave")) if i == 1 else Vector2.ZERO
		draw_part(_part_texture(id + "_foot"), _at(feet[i].x, feet[i].y) + step(side) + raised)
	var loose := _loose_parts()
	for part: Array in loose:
		if part[2]:
			draw_part(_part_texture(part[0]), part[1])
	# In der Mündung der Bombarde sitzt der Kopf auch von hinten gesehen vorn.
	var is_head_behind := not shows_face() and id != &"bombard"
	if is_head_behind:
		_draw_head()
	draw_part(_part_texture(id + "_body"), _torso())
	if not is_head_behind:
		_draw_head()
	for part: Array in loose:
		if not part[2]:
			draw_part(_part_texture(part[0]), part[1])
	if boss.is_using(&"burrow"):
		_draw_hills()


func _torso() -> Vector2:
	var sway := sin(_age * 3.0) if boss.body.id == &"priest" else 0.0
	return (_at(0, TORSO[boss.body.id]) + _shiver() + Vector2(0, bob() + sway)).round()


## Zittert, bevor etwas Heftiges losgeht.
func _shiver() -> Vector2:
	var strength := maxf(_winding(&"charge"), _winding(&"burst"))
	return Vector2(roundf(sin(_age * 60.0) * 1.5 * strength), 0)


func _draw_head() -> void:
	if _has_springs():
		var neck := _neck()
		var gap := (neck.y - _head().y - _head_texture(true).get_height() / 2.0) / COILS
		for i in COILS:
			draw_part(_part_texture("leaper_coil"), neck - Vector2(0, gap * i + size))
	draw_part(_head_texture(shows_face()), _head())
	if boss.head.id == &"bombard" and shows_face():
		draw_part(_part_texture("bombard_lens"), _lens(_head()))


func _sink() -> float:
	var sink := SINK[boss.head.id]
	return minf(sink, MAX_SINK_ON_DRILL) if boss.body.id == &"drill" else sink


func _neck() -> Vector2:
	return _torso() + Vector2(0, NECK[boss.body.id] - TORSO[boss.body.id]) * size


func _head() -> Vector2:
	var at := _neck() + Vector2(actor.facing.x * 2.0 * size, 0)
	at.y += _sink() * size - _head_texture(true).get_height() / 2.0
	match boss.head.id:
		&"thunder":
			# Der Widder trägt den Kopf vorn und senkt vor dem Ansturm die Hörner.
			var low := 3.0 if _is_striking(&"charge") else 3.0 * _winding(&"charge")
			at += Vector2(actor.facing.x * 3.0, maxf(0.0, actor.facing.y * 2.0) + low) * size
		&"leaper":
			at.y -= _spring() * size
		&"priest":
			at.y -= sin(_age * 4.0) * 0.7 * size
	# Der Kopf ruckt hoch, wenn die Kugel unter ihm herausfliegt.
	at.y -= 1.5 * size * _winding(&"mortar")
	return at.round()


## Wie weit die Federn unter der Kuppel ausgezogen sind.
func _spring() -> float:
	if not boss.is_using(&"jump"):
		return 4.0
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP:
			return 7.0 if boss.is_hidden() else lerpf(4.0, 0.0, _winding(&"jump") / _jump().takeoff)
		AttackRunner.Phase.ACTIVE: return 0.0
	return 4.0 * actor.attack.progress() + sin(_age * 25.0) * 0.8


func _lift() -> float:
	if boss.is_using(&"jump"):
		var flight := _jump().flight(boss)
		return -roundf(4.0 * flight * (1.0 - flight) * JUMP_HEIGHT * size)
	if boss.is_using(&"burrow"):
		if actor.attack.phase == AttackRunner.Phase.WINDUP:
			return 8.0 * size * minf(1.0, actor.attack.progress() / _burrow().dug_in_at)
		if actor.attack.phase == AttackRunner.Phase.ACTIVE:
			return -8.0 * size
		return -8.0 * size * (1.0 - ease(actor.attack.progress(), 0.3))
	return 0.0


func _jump() -> JumpSkill:
	return boss.skill(&"jump")


func _burrow() -> BurrowSkill:
	return boss.skill(&"burrow")


## Teile, die lose am Körper hängen: Name, Ort und ob sie hinter dem Rumpf liegen.
func _loose_parts() -> Array[Array]:
	var parts: Array[Array] = []
	if boss.skill(&"fist"):
		for side: float in [-1.0, 1.0]:
			parts.append(["colossus_fist", _fist(side), _fist(side).y < _lift() and not _winding(&"fist")])
	if boss.skill(&"summon"):
		for side: float in [-1.0, 1.0]:
			var sway := sin(_age * 3.0 + side) * 1.5
			var call_height := 14.0 * ease(_winding(&"summon"), 0.4)
			parts.append(["priest_stone", _at(side * (15.0 - 4.0 * _winding(&"summon")), -7 + sway - call_height), false])
	if boss.skill(&"dash"):
		for offset: float in [0.0, PI]:
			var blade := _blade(offset)
			parts.append(["priest_blade", blade, blade.y < _head().y])
	if boss.skill(&"burrow"):
		var rise := 6.0 if _is_striking(&"burrow") else 0.0
		parts.append(["drill_claw_left", _at(-13, -3 - rise) + Vector2(0, bob()), false])
		parts.append(["drill_claw_right", _at(13, -3 - rise) + Vector2(0, bob()), false])
	if boss.skill(&"shield"):
		if boss.body.id == &"leaper":
			parts.append(["leaper_fist", beside(1, 12 * size) + Vector2(0, bob() + _lift()), false])
		var shield := _shield()
		parts.append([_shield_sprite(), shield + Vector2(0, -4 * size), shield.y < _lift()])
	return parts


func _fist(side: float) -> Vector2:
	var attack := actor.attack
	var rest := beside(side, 13.0 * size) + Vector2(0, bob() + _lift())
	if not boss.is_using(&"fist"):
		return rest
	var raised := Vector2(side * 9.0, -20) * size
	var down := attack.direction * (attack.data.reach - 8.0 * size - 4.0) \
		+ attack.direction.rotated(PI / 2.0) * side * 6.0 * size
	match attack.phase:
		AttackRunner.Phase.WINDUP: return rest.lerp(raised, ease(attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return raised.lerp(down, minf(1.0, attack.progress() * 2.0))
	return down.lerp(rest, ease(attack.progress(), 2.0))


func _blade(offset: float) -> Vector2:
	var angle := _age * 5.0 + offset
	var around := _head() + Vector2(cos(angle), sin(angle)) * BLADE_ORBIT * size
	if not boss.is_using(&"dash"):
		return around
	var aimed := _torso() + (actor.facing * 13.0 + actor.facing.orthogonal() * (5.0 if offset else -5.0)) * size
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: return around.lerp(aimed, ease(actor.attack.progress(), 0.4))
		AttackRunner.Phase.ACTIVE: return aimed
	return aimed.lerp(around, actor.attack.progress())


func _shield_sprite() -> String:
	if absf(actor.facing.y) <= 0.45:
		return "leaper_shield_side"
	return "leaper_shield_front" if actor.facing.y > 0 else "leaper_shield_back"


func _shield() -> Vector2:
	var forward := 12.0
	var drop := 0.0
	if boss.is_using(&"shield"):
		match actor.attack.phase:
			AttackRunner.Phase.WINDUP: forward -= 6.0 * actor.attack.progress()
			AttackRunner.Phase.ACTIVE: forward = 20.0
	if not (boss.skill(&"shield") as ShieldSkill).is_up(boss):
		drop = 1.0 - ease(actor.attack.progress(), 4.0)
	# Beim Erholen hängt er zur Seite und gibt den Körper frei.
	var at := actor.facing * Vector2(forward, forward * 0.6) * (1.0 - 0.6 * drop) * size
	return (at + beside(-1, 13.0 * drop * size) + Vector2(0, 4.0 * drop * size + bob() + _lift())).round()


## Verdecken Kopf oder Schild den Kern in der Brust?
func _is_core_covered() -> bool:
	return boss.head.id in [&"thunder", &"priest"] or boss.skill(&"shield") != null and _shield().y >= _lift()


func _lens(head: Vector2) -> Vector2:
	return (head + actor.facing * Vector2(4, 3) * size).round()


func _draw_under(canvas: Node2D) -> void:
	if not (boss.is_using(&"burrow") and boss.is_hidden()):
		draw_shadow(canvas, shadow_width)
	if not _shows_beam_on_top():
		_draw_attack(canvas)


func _draw_over(canvas: Node2D) -> void:
	super(canvas)
	if _shows_beam_on_top():
		_draw_attack(canvas)


## Nur nach oben verdeckt der Boss seinen Strahl.
func _shows_beam_on_top() -> bool:
	return boss.is_using(&"beam") and shows_face()


func _draw_attack(canvas: Node2D) -> void:
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: draw_warning(canvas)
		AttackRunner.Phase.ACTIVE: draw_strike(canvas)


func draw_warning(canvas: Node2D) -> void:
	match boss.current.id:
		&"beam": draw_beam_warning(canvas, Beamer.length_from(actor), BeamSkill.HALF_WIDTH)
		&"charge": draw_lane(canvas, boss.current.distance, actor.radius)
		&"dash": draw_lane(canvas, (boss.current as DashSkill).lane(), actor.radius)
		&"wave": draw_wave_warning(canvas)
		&"mortar": pass # Den Einschlag zeigen die Geschosse.
		&"jump": draw_landing(canvas, _jump().landing - actor.global_position, _jump().flight(boss),
			boss.is_hidden())
		&"burrow":
			if _burrow().is_settled(boss):
				draw_landing(canvas, Vector2.ZERO, inverse_lerp(_burrow().settled_at, 1.0, actor.attack.progress()), true)
		&"summon":
			for spot in (boss.current as SummonSkill).spots(boss):
				draw_summoning(canvas, spot, actor.attack.progress())
		&"shot":
			var shot := boss.current as ShotSkill
			for degrees in shot.directions:
				draw_aim(canvas, actor.attack.direction.rotated(deg_to_rad(degrees)), 150.0, shot.has_locked_aim(boss))
		_: super(canvas)


func _on_attack_struck() -> void:
	match boss.current.id:
		&"charge", &"dash": pass # Zeichnen ihren Staub selbst, solange er rennt.
		&"burst": Effect.explosion(actor.get_parent(), actor.position, actor.attack.data.reach, true)
		&"wave": Effect.dust(actor.get_parent(), actor.position, Vector2.RIGHT, 360.0, 36.0)
		_: super()


func draw_strike(canvas: Node2D) -> void:
	match boss.current.id:
		&"beam": draw_beam(canvas, Beamer.length_from(actor), BeamSkill.HALF_WIDTH)
		&"charge", &"dash": draw_dust(canvas, 7.0)
		&"wave": canvas.draw_colored_polygon(circle(24.0), Color(Glow.DANGER_BRIGHT, 0.9))
		&"mortar", &"summon", &"shot": pass
		_: super(canvas)


func draw_eyes(canvas: Node2D) -> void:
	var id := boss.body.id
	if shows_face():
		draw_face(canvas, boss.head.id, _head(), size, eye_color(), actor.facing, heat())
		if id == &"drill":
			PixelArt.draw_disc(canvas, _torso() + Vector2(0, -0.5 * size),
				(2.5 + 1.5 * maxf(_winding(&"burst"), 0.5 + 0.5 * sin(_age * 5.0))) * size, eye_color())
		elif id in [&"colossus", &"leaper"] and not _is_core_covered():
			var core := _torso() + Vector2(-1.5, -1.5) * size
			canvas.draw_rect(Rect2(core.round(), Vector2.ONE * roundf(3 * size)), eye_color())
	if _winding(&"mortar"):
		PixelArt.draw_disc(canvas, _neck(), 5.0 * size * _winding(&"mortar"), Glow.DANGER_BRIGHT)
	if boss.skill(&"shield") and (boss.skill(&"shield") as ShieldSkill).is_up(boss) and actor.facing.y >= -0.45:
		var width := (4.0 if actor.facing.y > 0.45 else 1.0) * size
		canvas.draw_rect(Rect2((_shield() + Vector2(-width / 2.0, -8.0 * size)).round(),
			Vector2(width, 6 * size)), Glow.RUNE)


## Augen eines Kopfs von vorn, um [param center]. Auch für die Karte.
static func draw_face(canvas: CanvasItem, id: StringName, center: Vector2, scaling: float, color: Color,
		look := Vector2.ZERO, hot := 0.5) -> void:
	if id == &"colossus":
		PixelArt.draw_disc(canvas, center + (Vector2(0, 1) + look) * scaling, (1.5 if hot < 0.6 else 2.5) * scaling, color)
	elif id == &"bombard":
		var lens := center + look * Vector2(4, 3) * scaling
		PixelArt.draw_disc(canvas, lens, (1.5 if hot < 0.6 else 2.5) * scaling, color)
	else:
		for eye: Rect2 in EYES[id]:
			canvas.draw_rect(Rect2((center + eye.position * scaling).round(), (eye.size * scaling).round()), color)


## Kopf von vorn um den Ursprung, für die Karte.
static func draw_portrait(canvas: CanvasItem, id: StringName, eyes: Color, alpha: float) -> void:
	var parts: Array[String] = [id + "_head_front"]
	if id == &"bombard":
		parts.append("bombard_lens")
	for part in parts:
		var sprite := texture(MINI + "_" + part)
		canvas.draw_texture(sprite, (-sprite.get_size() / 2.0).round(), Color(1, 1, 1, alpha))
	draw_face(canvas, id, Vector2.ZERO, SCALES[MINI], Color(eyes, alpha))
