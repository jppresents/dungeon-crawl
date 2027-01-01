class_name Effect
extends Node2D
## Kurzer Effekt am Boden: Explosion, Staub, Wölkchen der Füße oder ein zerplatzendes Geschoss.
## Reine Darstellung, macht keinen Schaden und räumt sich selbst weg.
## Die Wölkchen bleiben in der Trefferfläche, damit nichts gefährlicher aussieht, als es ist.

const SMALL := preload("res://assets/puff_small.png")
const MEDIUM := preload("res://assets/puff_medium.png")
const LARGE := preload("res://assets/puff_large.png")
const FRAMES := 6

const DUST := Color("a89f98")
const SMOKE := Color("6b6470")
const FLASH_TIME := 0.16
## Ab dieser Reichweite nimmt der Staub mittlere statt kleiner Wölkchen.
const WIDE := 30.0
## Abstand der Staubwölkchen am Rand der Trefferfläche.
const DUST_STEP := 9.0
## Wölkchen des Spielers sind durchscheinend, weil sie oft zu sehen sind.
const STEP_DUST := Color(DUST, 0.65)
const ROLL_DUST := Color(DUST, 0.75)
const ROLL_PUFFS := 7
## So weit fächern die Wölkchen der Rolle zu jeder Seite auf.
const ROLL_SPREAD := 1.5

class Puff:
	var sheet: Texture2D
	var at: Vector2
	var velocity: Vector2
	var delay: float
	var life: float
	var tint: Color
	## Farbe am Ende, bei Feuer dunkler als am Anfang.
	var fades_to: Color

var _puffs: Array[Puff] = []
var _fire: Array[Puff] = []
## Glühende Splitter: Ort und Geschwindigkeit.
var _sparks: Array[Vector4] = []
var _spark_life := 0.25
var _flash_reach := 0.0
## Farben des Feuers am Anfang und am Ende.
var _hot := Glow.DANGER_BRIGHT
var _cooled := Glow.DANGER
var _age := 0.0
var _length := 0.0
var _glow: Node2D
var _ground: Node2D


## Feuerball mit Rauch und Staub in der Größe von [param reach].
## Mit [param stops_at_walls] bleibt er auf der eigenen Seite einer Wand, mit
## [param friendly] ist er golden wie alles vom Spieler.
static func explosion(parent: Node, at: Vector2, reach: float, stops_at_walls := false,
		friendly := false) -> void:
	var effect := _create(parent, at)
	if friendly:
		effect._hot = Glow.GOLD_BRIGHT
		effect._cooled = Glow.GOLD
	effect._flash_reach = reach
	var sheet := LARGE if reach > 20.0 else MEDIUM
	var spread := reach - _radius(sheet)
	for i in roundi(reach / 3.0):
		# Goldener Winkel: füllt die Fläche gleichmäßig.
		var spot := Vector2.from_angle(i * 2.4 + randf()) * sqrt(i / (reach / 3.0)) * spread
		if stops_at_walls and not effect._is_free(spot):
			continue
		var share := spot.length() / reach
		effect._add(effect._fire, sheet, spot, spot * 0.5, share * 0.08,
			randf_range(0.24, 0.34), effect._hot, effect._cooled)
		effect._add(effect._puffs, sheet, spot * 0.9, Vector2(0, randf_range(-26, -14)),
			0.14 + randf() * 0.1, randf_range(0.4, 0.6), SMOKE, SMOKE)
	effect._add_dust(Vector2.RIGHT, 360.0, reach, stops_at_walls)
	effect._add_sparks(10, Vector2.ZERO, reach * 2.5)


## Staub am Rand eines Schlags in Richtung [param direction].
static func dust(parent: Node, at: Vector2, direction: Vector2, arc_degrees: float, reach: float) -> void:
	_create(parent, at)._add_dust(direction, arc_degrees, reach, true)


## Wölkchen, die ein Fuß beim Rennen in Richtung [param direction] aufwirbelt.
## Mit [param foot] liegen sie unter der Figur an der Stelle [param at].
static func step_dust(parent: Node, at: Vector2, foot: Vector2, direction: Vector2) -> void:
	var effect := _create(parent, at)
	for i in 2:
		effect._add_kicked(SMALL, foot - direction * i * 5.0,
			(-direction).rotated(randf_range(-0.8, 0.8)) * randf_range(6, 16),
			i * 0.05, randf_range(0.4, 0.55), STEP_DUST)


## Wusch: Beim Abstoßen in Richtung [param direction] stieben Wölkchen nach hinten und
## zur Seite weg. [param foot] wie bei [method step_dust].
static func roll_dust(parent: Node, at: Vector2, foot: Vector2, direction: Vector2) -> void:
	var effect := _create(parent, at)
	for i in ROLL_PUFFS:
		var turn := lerpf(-ROLL_SPREAD, ROLL_SPREAD, i / (ROLL_PUFFS - 1.0))
		# In der Mitte am größten und am weitesten.
		var share := 1.0 - absf(turn) / ROLL_SPREAD
		var way := (-direction).rotated(turn + randf_range(-0.15, 0.15))
		effect._add_kicked(MEDIUM if share > 0.3 else SMALL, foot + way * 5.0,
			way * lerpf(28.0, 50.0, share), randf() * 0.04, randf_range(0.32, 0.48), ROLL_DUST)


## Eine Kugel zerplatzt. Die Splitter fliegen dorthin zurück, wo sie herkam.
static func pop(parent: Node, at: Vector2, direction: Vector2) -> void:
	var effect := _create(parent, at)
	effect._add(effect._fire, MEDIUM, Vector2.ZERO, Vector2.ZERO, 0.0, 0.2,
		Glow.DANGER_BRIGHT, Glow.DANGER)
	for i in 4:
		var way := (-direction).rotated(randf_range(-1.3, 1.3))
		effect._add(effect._fire, SMALL, way * 3.0, way * randf_range(25, 55), 0.03,
			randf_range(0.2, 0.32), Glow.DANGER, Glow.DANGER.darkened(0.4))
	effect._add_sparks(7, -direction, 90.0)


static func _create(parent: Node, at: Vector2) -> Effect:
	var effect := Effect.new()
	effect.position = at
	parent.add_child(effect)
	return effect


static func _radius(sheet: Texture2D) -> float:
	return sheet.get_height() / 2.0 - 2.0


func _ready() -> void:
	light_mask = Glow.OBJECT_LAYER
	_ground = Glow.layer(_draw_flash, true)
	_glow = Glow.layer(_draw_glow)
	add_child(_ground)
	add_child(_glow)


func _process(delta: float) -> void:
	_age += delta
	if _age >= _length:
		queue_free()
	queue_redraw()
	_ground.queue_redraw()
	_glow.queue_redraw()


func _add(list: Array[Puff], sheet: Texture2D, at: Vector2, velocity: Vector2, delay: float,
		life: float, tint: Color, fades_to: Color) -> void:
	var puff := Puff.new()
	puff.sheet = sheet
	puff.at = at
	puff.velocity = velocity
	puff.delay = delay
	puff.life = life
	puff.tint = tint
	puff.fades_to = fades_to
	list.append(puff)
	_length = maxf(_length, delay + life)


func _add_dust(direction: Vector2, arc_degrees: float, reach: float, stops_at_walls: bool) -> void:
	var sheet := MEDIUM if reach > WIDE else SMALL
	var rim := reach - _radius(sheet) - 2.0
	var arc := deg_to_rad(arc_degrees)
	var count := maxi(3, roundi(arc * rim / DUST_STEP))
	for i in count:
		var way := direction.rotated(arc * ((i + randf_range(0.2, 0.8)) / count - 0.5))
		var spot := way * rim * randf_range(0.75, 1.0)
		if not stops_at_walls or _is_free(spot):
			_add(_puffs, sheet, spot, way * 6.0 + Vector2(0, -8), randf() * 0.06,
				randf_range(0.3, 0.5), DUST, DUST)


## Weggetretener Staub, der dabei etwas aufsteigt. Fliegt nicht in Wände.
func _add_kicked(sheet: Texture2D, spot: Vector2, velocity: Vector2, delay: float, life: float,
		tint: Color) -> void:
	velocity.y -= 8.0
	if _is_free(spot + velocity * life):
		_add(_puffs, sheet, spot, velocity, delay, life, tint, tint)


## Ohne [param direction] fliegen die Splitter in alle Richtungen.
func _add_sparks(count: int, direction: Vector2, pace: float) -> void:
	for i in count:
		var way := direction.rotated(randf_range(-1.2, 1.2)) if direction \
			else Vector2.from_angle(TAU * (i + randf()) / count)
		way *= pace * randf_range(0.5, 1.0)
		_sparks.append(Vector4(0, 0, way.x, way.y))
	_length = maxf(_length, _spark_life)


## Steht zwischen der Mitte und [param spot] keine Wand?
func _is_free(spot: Vector2) -> bool:
	var ray := PhysicsRayQueryParameters2D.create(
		global_position, global_position + spot, Projectile.WALL_MASK)
	return get_world_2d().direct_space_state.intersect_ray(ray).is_empty()


func _draw() -> void:
	_draw_puffs(self, _puffs)


func _draw_glow(canvas: Node2D) -> void:
	_draw_puffs(canvas, _fire)
	var share := _age / _spark_life
	if share >= 1.0:
		return
	for spark in _sparks:
		var at := Vector2(spark.x, spark.y) + Vector2(spark.z, spark.w) * _age
		canvas.draw_rect(Rect2(at.round(), Vector2(2, 2) if share < 0.6 else Vector2.ONE),
			_hot if share < 0.5 else _cooled)


func _draw_puffs(canvas: Node2D, puffs: Array[Puff]) -> void:
	for puff in puffs:
		var share := (_age - puff.delay) / puff.life
		if share >= 0.0 and share < 1.0:
			PixelArt.draw_cell(canvas, puff.sheet, FRAMES, int(share * FRAMES),
				puff.at + puff.velocity * (_age - puff.delay), puff.tint.lerp(puff.fades_to, share))


## Zeigt einen Moment lang genau, wo die Explosion trifft.
func _draw_flash(canvas: Node2D) -> void:
	if _flash_reach > 0.0 and _age < FLASH_TIME:
		canvas.draw_colored_polygon(ActorView.circle(_flash_reach),
			Color(_hot if GameFeel.FLASH else _cooled, 1.0 - _age / FLASH_TIME))
