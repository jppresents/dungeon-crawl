class_name ThrownHammer
extends Node2D
## Geworfener Kriegshammer. Geht durch Gegner hindurch und kommt immer zurück.

## Halbe Breite des Kopfs.
const WIDTH := 12.0
const SPIN := 22.0
## Tempo zu Beginn und am Umkehrpunkt.
const FAST := 480.0
const SLOW := 190.0
const BACK := 520.0
const CATCH := 12.0
## So schnell passt sich die Spirale an Wände an.
const SQUEEZE := 1100.0
const WIDEN := 260.0
const WALL_GAP := 8.0
const TRAIL := 7
## Die Mitte des Hammers liegt so weit vor dem Griff.
const MIDDLE := 11.0

var player: Player
var data: AttackData
var sprite: WeaponData
var direction := Vector2.RIGHT
var reach := 105.0
## Mehr als 0: Spirale mit so vielen Umdrehungen.
var turns := 0.0
var spiral_time := 1.2

var _age := 0.0
var _distance := 0.0
var _returning := false
var _struck: Array[Actor] = []
var _trail: Array[Vector2] = []


func _ready() -> void:
	light_mask = Glow.OBJECT_LAYER
	_distance = player.radius
	add_child(Glow.layer(_draw_shadow, true))
	add_child(Glow.layer(_draw_trail))
	add_child(Glow.light(Glow.SMALL, Glow.GOLD, 0.8))


func _physics_process(delta: float) -> void:
	_age += delta
	var from := global_position
	var to := _next(delta)
	player.sweep(data, from, to, WIDTH, _struck)
	global_position = to
	_trail.push_front(to)
	if _trail.size() > TRAIL:
		_trail.pop_back()
	if _returning and to.distance_to(player.global_position) <= CATCH:
		queue_free()


func _next(delta: float) -> Vector2:
	var home := player.global_position
	if _returning:
		return global_position.move_toward(home, BACK * delta)
	if turns > 0.0:
		return _next_in_spiral(home, delta)
	var step := direction * lerpf(FAST, SLOW, _distance / reach) * delta
	var ahead := global_position + step + direction * WALL_GAP
	if player.is_wall_between(global_position, ahead):
		_returning = true
		player.special_sound.emit("plink")
		return global_position
	_distance += step.length()
	_returning = _distance >= reach
	return global_position + step


## Kreist um den Spieler, auch wenn er läuft. Wände drücken die Bahn nach innen.
func _next_in_spiral(home: Vector2, delta: float) -> Vector2:
	var share := minf(1.0, _age / spiral_time)
	_returning = share >= 1.0
	var way := direction.rotated(share * turns * TAU)
	var free := maxf(0.0, player.free_length(way, reach + WALL_GAP) - WALL_GAP)
	var wanted := minf(free, lerpf(player.radius, reach, share))
	_distance = move_toward(_distance, wanted, (SQUEEZE if wanted < _distance else WIDEN) * delta)
	return home + way * _distance


func _process(_delta: float) -> void:
	queue_redraw()
	for i in 2:
		(get_child(i) as Node2D).queue_redraw()


func _draw() -> void:
	var angle := direction.angle() + _age * SPIN
	PixelArt.draw(self, sprite.frame(angle), -Vector2.from_angle(angle) * MIDDLE)


func _draw_shadow(canvas: Node2D) -> void:
	PixelArt.draw_shadow(canvas, Vector2(0, ActorView.GROUND + 6.0), 8.0)


func _draw_trail(canvas: Node2D) -> void:
	for i in range(1, _trail.size()):
		var share := 1.0 - float(i) / TRAIL
		canvas.draw_line(_trail[i - 1] - global_position, _trail[i] - global_position,
			Color(Glow.GOLD, 0.5 * share), 10.0 * share)
