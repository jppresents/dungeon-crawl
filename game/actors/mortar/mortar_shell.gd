class_name MortarShell
extends Node2D
## Fliegt im Bogen und schlägt an ihrer Position ein. Trifft erst dort.

signal landed

const HEIGHT := 78.0
const BLAST_TIME := 0.16

var data: AttackData
var target_group := &""
var flight_time := 1.0
## Abwurfpunkt, relativ zum Einschlag.
var start := Vector2.ZERO

var _elapsed := 0.0
var _has_landed := false


func _ready() -> void:
	add_child(Glow.layer(_draw_ground, true))
	var shell := Glow.layer(_draw_shell)
	shell.z_index = 1
	add_child(shell)


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= flight_time and not _has_landed:
		_has_landed = true
		landed.emit()
		for node in get_tree().get_nodes_in_group(target_group):
			var target := node as Actor
			if data.covers(global_position, Vector2.RIGHT, target.global_position, target.radius):
				target.receive_hit(data, global_position)
	if _elapsed >= flight_time + BLAST_TIME:
		queue_free()


func _process(_delta: float) -> void:
	for layer: Node2D in get_children():
		layer.queue_redraw()


func _draw_ground(canvas: Node2D) -> void:
	if _has_landed:
		var fade := 1.0 - (_elapsed - flight_time) / BLAST_TIME
		canvas.draw_colored_polygon(ActorView.circle(data.reach), Color(Glow.DANGER_BRIGHT, fade))
		return
	var area := ActorView.circle(data.reach)
	canvas.draw_colored_polygon(area, Color(Glow.DANGER, 0.22))
	canvas.draw_colored_polygon(
		ActorView.circle(data.reach * maxf(_elapsed / flight_time, 0.05)), Color(Glow.DANGER, 0.4))
	area.append(area[0])
	canvas.draw_polyline(area, Color(Glow.DANGER, 0.8), 1.0)


func _draw_shell(canvas: Node2D) -> void:
	if _has_landed:
		return
	for i in range(3, -1, -1):
		var share := maxf(0.0, _elapsed / flight_time - i * 0.035)
		var at := start.lerp(Vector2.ZERO, share) + Vector2(0, -sin(share * PI) * HEIGHT - 8.0 * (1.0 - share))
		if i:
			PixelArt.draw_disc(canvas, at, 5 - i, Color(Glow.DANGER, 0.6 / i))
		else:
			PixelArt.draw_disc(canvas, at, 5, Glow.DANGER)
			PixelArt.draw_disc(canvas, at, 3, Glow.DANGER_BRIGHT)
