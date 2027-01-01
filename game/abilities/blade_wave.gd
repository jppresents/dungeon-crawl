class_name BladeWave
extends Node2D
## Klingenwelle des Schwerts. Geht durch Gegner hindurch, Wände halten sie auf.

const START_WIDTH := 12.0
const END_WIDTH := 24.0
## So lang ist die Sichel nach hinten gebogen, als Anteil ihrer Breite.
const BEND := 0.7
const FADE := 30.0

var player: Player
var data: AttackData
var direction := Vector2.RIGHT
var reach := 190.0

var _flown := 0.0
var _struck: Array[Actor] = []


func _ready() -> void:
	add_child(Glow.layer(_draw_wave))
	add_child(Glow.light(Glow.SMALL, Glow.GOLD, 1.0))


func _physics_process(delta: float) -> void:
	var from := global_position
	var to := from + direction * data.projectile_speed * delta
	_flown += from.distance_to(to)
	if _flown > reach or player.is_wall_between(from, to):
		queue_free()
		return
	player.sweep(data, from, to, _width(), _struck)
	global_position = to


func _process(_delta: float) -> void:
	(get_child(0) as Node2D).queue_redraw()


func _width() -> float:
	return lerpf(START_WIDTH, END_WIDTH, minf(1.0, _flown / reach))


func _draw_wave(canvas: Node2D) -> void:
	var fade := clampf((reach - _flown) / FADE, 0.0, 1.0)
	for part: Vector2 in [Vector2(11, 0.5), Vector2(5, 1)]:
		var tint := Color(Glow.GOLD if part.y < 1.0 else Glow.GOLD_BRIGHT, part.y * fade)
		var clear := Color(tint, 0.0)
		for i in 12:
			var a := i / 6.0 - 1.0
			var b := (i + 1) / 6.0 - 1.0
			canvas.draw_primitive(PackedVector2Array([
					_rim(a), _rim(b), _rim(b) - direction * part.x * (1.0 - b * b),
					_rim(a) - direction * part.x * (1.0 - a * a)]),
				PackedColorArray([tint, tint, clear, clear]), PackedVector2Array())


## Vordere Kante, [param across] läuft von -1 bis 1.
func _rim(across: float) -> Vector2:
	return direction.orthogonal() * across * _width() + direction * (1.0 - across * across * BEND) * 10.0
