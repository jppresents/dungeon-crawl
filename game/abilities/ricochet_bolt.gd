class_name RicochetBolt
extends Projectile
## Querschläger der Armbrust. Nach jedem Abprallen trifft er dieselben Gegner noch einmal.

const WIDTH := 6.0
const TRAIL := 9

var bounces := 6

var _struck: Array[Actor] = []
var _trail: Array[Vector2] = []


func _physics_process(delta: float) -> void:
	var player := shooter as Player
	var from := global_position
	var to := from + direction * data.projectile_speed * delta
	var ray := PhysicsRayQueryParameters2D.create(from, to + direction * RADIUS, WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	if wall:
		to = wall.position - direction * RADIUS
	player.sweep(data, from, to, WIDTH, _struck)
	global_position = to
	_trail.push_front(to)
	if _trail.size() > TRAIL:
		_trail.pop_back()
	if not wall:
		return
	hit_wall.emit()
	# Ohne Richtung steckt er schon in der Wand.
	if bounces == 0 or wall.normal == Vector2.ZERO:
		queue_free()
		return
	bounces -= 1
	direction = direction.bounce(wall.normal)
	_struck.clear()


func _process(_delta: float) -> void:
	(get_child(0) as Node2D).queue_redraw()


func _draw_glow(canvas: Node2D) -> void:
	for i in range(1, _trail.size()):
		var share := 1.0 - float(i) / TRAIL
		canvas.draw_line(_trail[i - 1] - global_position, _trail[i] - global_position,
			Color(Glow.GOLD, 0.7 * share), 7.0 * share)
	PixelArt.draw_disc(canvas, Vector2.ZERO, 6, Color(Glow.GOLD, 0.5))
	PixelArt.draw_turned(canvas, ARROW, WeaponData.STEPS, direction.angle())
