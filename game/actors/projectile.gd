class_name Projectile
extends Node2D
## Fliegt geradeaus und trifft das erste Ziel oder eine Wand. Kugeln zerplatzen dabei.
## Wer gerade unverwundbar ist, wird durchflogen.

signal hit_wall

const RADIUS := 4.0
const MAX_LIFETIME := 4.0
const WALL_MASK := 1
const ARROW := preload("res://assets/arrow.png")

var data: AttackData
var direction := Vector2.RIGHT
var target_group := &""
var shooter: Actor
## Viele Geschosse auf einmal wären zusammen zu hell und für Handys zu teuer.
var has_light := true

var _lifetime := 0.0


func _ready() -> void:
	add_child(Glow.layer(_draw_glow))
	if has_light:
		add_child(Glow.light(Glow.SMALL, Glow.GOLD if _is_arrow() else Glow.DANGER, 0.9))


func _physics_process(delta: float) -> void:
	var from := global_position
	var to := from + direction * data.projectile_speed * delta
	_lifetime += delta
	for node in get_tree().get_nodes_in_group(target_group):
		var target := node as Actor
		var nearest := Geometry2D.get_closest_point_to_segment(target.global_position, from, to)
		if nearest.distance_to(target.global_position) <= RADIUS + target.radius \
				and target.receive_hit(data, target.global_position - direction):
			# Der Schütze kann inzwischen besiegt sein.
			if is_instance_valid(shooter):
				shooter.confirm_hit(target, data)
			_end(nearest)
			return
		if nearest.distance_to(target.global_position) <= RADIUS + target.radius \
				and target.stops_projectiles():
			_end(nearest)
			return
	var ray := PhysicsRayQueryParameters2D.create(from, to, WALL_MASK)
	var wall := get_world_2d().direct_space_state.intersect_ray(ray)
	if wall:
		hit_wall.emit()
		_end(wall.position - direction * RADIUS)
	elif _lifetime > MAX_LIFETIME:
		_end(to)
	global_position = to


func _end(at: Vector2) -> void:
	if not _is_arrow():
		Effect.pop(get_parent(), at, direction)
	queue_free()


## Der Spieler schießt Pfeile, Maschinen rote Kugeln.
func _is_arrow() -> bool:
	return target_group == &"enemies"


func _draw_glow(canvas: Node2D) -> void:
	if _is_arrow():
		canvas.draw_line(-direction * 22.0, -direction * 6.0, Color(Glow.GOLD, 0.5), 2.0)
		PixelArt.draw_turned(canvas, ARROW, WeaponData.STEPS, direction.angle())
		return
	for i in range(3, 0, -1):
		PixelArt.draw_disc(canvas, -direction * i * 5.0, RADIUS - i * 0.8, Color(Glow.DANGER, 0.6 / i))
	PixelArt.draw_disc(canvas, Vector2.ZERO, RADIUS + 1, Glow.DANGER)
	PixelArt.draw_disc(canvas, Vector2.ZERO, RADIUS - 2, Glow.DANGER_BRIGHT)
