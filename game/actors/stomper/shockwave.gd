class_name Shockwave
extends Node2D
## Ring, der über den Boden läuft. Trifft nur, wo er gerade ist: durchrollen hilft.

const START_RADIUS := 10.0
const BAND := 3.0

var data: AttackData
var target_group := &""

var _radius := START_RADIUS
var _already_hit: Array[Node] = []


func _ready() -> void:
	add_child(Glow.layer(_draw_ring, true))


func _physics_process(delta: float) -> void:
	_radius += data.projectile_speed * delta
	if _radius > data.reach:
		queue_free()
		return
	for node in get_tree().get_nodes_in_group(target_group):
		var target := node as Actor
		var distance := global_position.distance_to(target.global_position)
		if target not in _already_hit and absf(distance - _radius) <= BAND + target.radius * 0.6 \
				and target.receive_hit(data, global_position):
			_already_hit.append(target)


func _process(_delta: float) -> void:
	(get_child(0) as Node2D).queue_redraw()


func _draw_ring(canvas: Node2D) -> void:
	var fade := clampf((data.reach - _radius) / 25.0, 0.0, 1.0)
	for part: Vector3 in [Vector3(-5, 3, 0.3), Vector3(0, 5, 0.9), Vector3(1, 2, 1)]:
		var ring := ActorView.circle(maxf(1.0, _radius + part.x))
		ring.append(ring[0])
		canvas.draw_polyline(ring,
			Color(Glow.DANGER if part.y > 2 else Glow.DANGER_BRIGHT, part.z * fade), part.y)
