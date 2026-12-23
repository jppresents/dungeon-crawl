class_name EnemyView
extends ActorView
## Gemeinsames aller Maschinen: setzen sich beim Erscheinen zusammen, glühen vor
## dem Angriff auf und zerfallen in ihre Teile.

const IDLE_GLOW := 0.35
const BLOCK_TIME := 0.18
const MATERIAL := preload("res://actors/enemy_material.gdshader")
## So viel höher steht die Lebensanzeige je Schadensstufe, damit Hörner darunter passen.
const SPIKE_ROOM: Array[float] = [0.0, 3.0, 6.0, 8.0]

## Je Lebensstufe eines für alle Gegner.
static var _materials: Array[ShaderMaterial] = []

## Höhe der Lebensanzeige über dem Boden.
@export var bar_height := 27.0
@export var bar_width := 24.0
@export var shadow_width := 9.0
## Kleine Gegner in Gruppen verzichten auf ein eigenes Licht.
@export var has_light := true

var _age := 0.0
var _light: PointLight2D
var _block_left := 0.0

@onready var enemy: Enemy = get_parent()


func _ready() -> void:
	super()
	_light = Glow.light(Glow.SMALL, Glow.DANGER, 0.0)
	_light.position = Vector2(0, -6) * size
	_light.texture_scale = size
	_light.enabled = has_light
	add_child(_light)
	scatter = 1.0
	if enemy.health_tier or enemy.damage_tier:
		material = material_for(enemy.health_tier)
	enemy.blocked.connect(func() -> void: _block_left = BLOCK_TIME)
	enemy.attack_struck.connect(_on_attack_struck)


static func material_for(tier: int) -> ShaderMaterial:
	if _materials.is_empty():
		for i in Enemy.MAX_TIER + 1:
			var made := ShaderMaterial.new()
			made.shader = MATERIAL
			made.set_shader_parameter("tier", i)
			_materials.append(made)
	return _materials[tier]


## Ein Schlag wirbelt Staub auf, so weit er reicht.
func _on_attack_struck() -> void:
	var attack := actor.attack
	if not attack.data.is_ranged():
		Effect.dust(actor.get_parent(), actor.position, attack.direction,
			attack.data.arc_degrees, attack.data.reach)


## Dornen und Hörner sitzen an den Teilen und machen deshalb jede Bewegung mit.
func _draw_sprite(texture: Texture2D, corner: Vector2, tint: Color) -> void:
	var stages: Array = []
	if enemy.damage_tier:
		stages = Spikes.PARTS.get(StringName(texture.resource_path.get_file().get_basename()), [])
	if stages:
		_draw_spikes(stages[enemy.damage_tier - 1][0], corner, tint)
	super(texture, corner, tint)
	if stages:
		_draw_spikes(stages[enemy.damage_tier - 1][1], corner, tint)


func _draw_spikes(layer: Array, corner: Vector2, tint: Color) -> void:
	var region: Rect2 = layer[0]
	if region.has_area():
		draw_texture_rect_region(Spikes.SHEET, Rect2(corner + layer[1], region.size), region, tint)


## Platz für Hörner zwischen Kopf und Lebensanzeige.
func spike_room() -> float:
	return SPIKE_ROOM[enemy.damage_tier]


## Wie stark die Maschine glüht, von 0 bis 1. Steigt beim Ausholen bis zum Schlag.
func heat() -> float:
	if enemy.is_stunned():
		return 0.1
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: return lerpf(IDLE_GLOW, 1.0, actor.attack.progress())
		AttackRunner.Phase.ACTIVE: return 1.0
		AttackRunner.Phase.RECOVERY: return IDLE_GLOW * actor.attack.progress()
	return IDLE_GLOW


func eye_color() -> Color:
	var hot := inverse_lerp(IDLE_GLOW, 1.0, heat())
	return Glow.DANGER.darkened(0.35).lerp(Glow.DANGER, 0.5 + hot) if hot < 0.5 \
		else Glow.DANGER.lerp(Glow.DANGER_BRIGHT, hot * 2.0 - 1.0)


func _animate(delta: float) -> void:
	_age += delta
	_block_left = maxf(0.0, _block_left - delta)
	if enemy.is_dead():
		scatter = 1.0 - enemy.corpse_ratio()
		modulate.a = minf(1.0, enemy.corpse_ratio() * 2.0)
	else:
		scatter = pow(1.0 - minf(1.0, _age / enemy.spawn_delay), 2.0)
	_light.energy = 0.0 if enemy.is_hidden() else heat() * 1.3 * (1.0 - scatter)


func _draw_under(canvas: Node2D) -> void:
	draw_shadow(canvas, shadow_width)
	match actor.attack.phase:
		AttackRunner.Phase.WINDUP: draw_warning(canvas)
		AttackRunner.Phase.ACTIVE: draw_strike(canvas)


func _draw_over(canvas: Node2D) -> void:
	if actor.is_dead() or scatter > 0.15 or actor.is_hidden():
		return
	draw_eyes(canvas)
	_draw_protection(canvas)
	if enemy.is_stunned():
		draw_stars(canvas, (GROUND - bar_height + 5.0) * size, _age)
	var top := roundf((GROUND - bar_height - spike_room()) * size)
	var bar := Rect2(-roundf(bar_width * size / 2.0), top, roundf(bar_width * size), 3)
	canvas.draw_rect(bar.grow(1), Color(0, 0, 0, 0.6))
	bar.size.x = ceilf(bar.size.x * actor.health / actor.max_health)
	canvas.draw_rect(bar, Glow.DANGER)


## Türkise Hülle, solange ein Wächterstein schützt. Abgeprallte Treffer sprühen Funken.
func _draw_protection(canvas: Node2D) -> void:
	var flash := _block_left / BLOCK_TIME
	if enemy.is_warded():
		var shell := PackedVector2Array()
		for point in circle(1.0):
			shell.append(Vector2(point.x * (actor.radius + 6.0),
				point.y * bar_height * size * 0.5 + (GROUND - bar_height * 0.45) * size))
		canvas.draw_colored_polygon(shell, Color(Glow.RUNE, 0.16 + flash * 0.5))
		shell.append(shell[0])
		canvas.draw_polyline(shell, Color(Glow.RUNE, 0.8), 1.0)
	elif flash > 0.0:
		for i in 6:
			var at := Vector2.from_angle(i * TAU / 6.0 + 0.4) * (8.0 + 12.0 * (1.0 - flash))
			canvas.draw_rect(Rect2((at + Vector2(0, -6)).round(), Vector2(2, 2)),
				Color(1, 1, 1, flash))


## Bahn eines Ansturms: volle Länge zeigt wo, die Füllung zeigt wann.
func draw_lane(canvas: Node2D, length: float, half_width: float) -> void:
	var along := actor.attack.direction
	var side := along.orthogonal() * half_width
	for share: float in [1.0, maxf(actor.attack.progress(), 0.05)]:
		var tip := along * length * share
		canvas.draw_colored_polygon(
			PackedVector2Array([side, tip + side, tip - side, -side]), Color(Glow.DANGER, 0.25))
	for edge: Vector2 in [side, -side]:
		canvas.draw_line(edge, along * length + edge, Color(Glow.DANGER, 0.7), 1.0)


## Staub hinter einem Ansturm.
func draw_dust(canvas: Node2D, thickness: float) -> void:
	for i in 5:
		var back := -actor.attack.direction * (actor.radius + i * 7.0) \
			+ actor.attack.direction.orthogonal() * sin(_age * 40.0 + i * 2.0) * thickness
		PixelArt.draw_disc(canvas, back + Vector2(0, 4), thickness - i, Color(Glow.DANGER_BRIGHT, 0.5 - i * 0.09))


## Dünne Linie: zielt noch mit. Breite Linie: Richtung steht fest, jetzt ausweichen.
func draw_aim(canvas: Node2D, direction: Vector2, length: float, is_locked: bool) -> void:
	if is_locked:
		canvas.draw_line(Vector2.ZERO, direction * length, Color(Glow.DANGER, 0.6), 5.0)
		canvas.draw_line(Vector2.ZERO, direction * length, Color(Glow.DANGER_BRIGHT, 0.7), 1.0)
	else:
		canvas.draw_line(Vector2.ZERO, direction * length, Color(Glow.DANGER, 0.5), 1.0)


## Landepunkt eines Sprungs. Er steht erst beim Absprung fest.
func draw_landing(canvas: Node2D, center: Vector2, flight: float, is_airborne: bool) -> void:
	var alpha := 1.0 if is_airborne else 0.35
	var area := circle(actor.attack.data.reach, center)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.22 * alpha))
	if is_airborne:
		canvas.draw_colored_polygon(
			circle(actor.attack.data.reach * maxf(flight, 0.05), center), Color(Glow.DANGER, 0.45))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.8 * alpha), 1.0)


func draw_beam_warning(canvas: Node2D, length: float, half_width: float) -> void:
	var tip := actor.attack.direction * length
	canvas.draw_line(Vector2.ZERO, tip, Color(Glow.DANGER, 0.15 + 0.35 * actor.attack.progress()),
		half_width * 2.0)
	canvas.draw_line(Vector2.ZERO, tip, Color(Glow.DANGER, 0.8), 1.0)


func draw_beam(canvas: Node2D, length: float, half_width: float) -> void:
	var tip := actor.attack.direction * length
	var width := half_width * 2.0 + sin(_age * 40.0)
	canvas.draw_line(Vector2.ZERO, tip, Color(Glow.DANGER, 0.4), width + 4.0)
	canvas.draw_line(Vector2.ZERO, tip, Glow.DANGER, width)
	canvas.draw_line(Vector2.ZERO, tip, Glow.DANGER_BRIGHT, width * 0.4)
	PixelArt.draw_disc(canvas, tip, half_width + 2.0 + sin(_age * 30.0) * 2.0, Color(Glow.DANGER_BRIGHT, 0.8))


## So weit läuft eine Ringwelle.
func draw_wave_warning(canvas: Node2D) -> void:
	var progress := actor.attack.progress()
	var area := circle(actor.attack.data.reach)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.05 + 0.07 * progress))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.5), 1.0)
	canvas.draw_colored_polygon(circle(4.0 + 14.0 * progress), Color(Glow.DANGER, 0.5))


## Hier erscheint gleich ein Splitterling. [param progress] läuft von 0 bis 1.
func draw_summoning(canvas: Node2D, center: Vector2, progress: float) -> void:
	var ring := circle(11.0 - 3.0 * progress, center)
	canvas.draw_colored_polygon(ring, Color(Glow.DANGER, 0.1 + 0.35 * progress))
	ring.append(ring[0])
	canvas.draw_polyline(ring, Color(Glow.DANGER, 0.9), 1.0)
	for i in 3:
		var from := center + Vector2.from_angle(_age * 4.0 + i * TAU / 3.0) * 11.0
		var to := center + Vector2.from_angle(_age * 4.0 + (i + 1) * TAU / 3.0) * 11.0
		canvas.draw_line(from, to, Color(Glow.DANGER, 0.7), 1.0)


## Die volle Fläche zeigt wo, die wachsende Füllung zeigt wann.
func draw_warning(canvas: Node2D) -> void:
	var attack := actor.attack
	var area := sector(attack.data.reach)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.22))
	canvas.draw_colored_polygon(
		sector(attack.data.reach * maxf(attack.progress(), 0.05)), Color(Glow.DANGER, 0.45))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.8), 1.0)


func draw_strike(canvas: Node2D) -> void:
	canvas.draw_colored_polygon(sector(actor.attack.data.reach), Color(Glow.DANGER_BRIGHT, 0.9))


func draw_eyes(_canvas: Node2D) -> void:
	pass
