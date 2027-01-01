class_name Soul
extends Node2D
## Seele eines Getroffenen: fliegt zum Spieler und heilt ihn.

const RISE_TIME := 0.2
const SPEED := 320.0
const TRAIL := 6

var player: Player
var heal := 4

var _age := 0.0
var _drift := Vector2.from_angle(randf() * TAU) * 60.0 + Vector2(0, -40)
var _trail: Array[Vector2] = []


func _ready() -> void:
	var glow := Glow.layer(_draw_glow)
	glow.z_index = 1
	add_child(glow)


func _physics_process(delta: float) -> void:
	_age += delta
	_trail.push_front(global_position)
	if _trail.size() > TRAIL:
		_trail.pop_back()
	if player.is_dead():
		queue_free()
	elif _age < RISE_TIME:
		global_position += _drift * delta
	else:
		global_position = global_position.move_toward(player.global_position, SPEED * delta)
		if global_position.distance_to(player.global_position) < 4.0:
			player.heal(heal)
			queue_free()


func _process(_delta: float) -> void:
	(get_child(0) as Node2D).queue_redraw()


func _draw_glow(canvas: Node2D) -> void:
	for i in range(_trail.size() - 1, 0, -1):
		PixelArt.draw_disc(canvas, _trail[i] - global_position, 3.0 - i * 0.4,
			Color(Glow.GOLD, 0.6 * (1.0 - float(i) / TRAIL)))
	PixelArt.draw_disc(canvas, Vector2.ZERO, 4, Glow.GOLD)
	PixelArt.draw_disc(canvas, Vector2.ZERO, 2, Glow.GOLD_BRIGHT)
