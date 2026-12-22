class_name Door
extends StaticBody2D
## Versperrt eine Türöffnung: als Gitter während eines Kampfes oder als Schloss.

const KEY_COLORS: Array[Color] = [
	Color("ffd166"), Color("06d6a0"), Color("ef8ad8"), Color("7cc6fe")]

const BARS := 5

var size := Vector2.ZERO
var lock := RoomPlan.NONE

var _shape := CollisionShape2D.new()


static func key_color(key: int) -> Color:
	return KEY_COLORS[key % KEY_COLORS.size()]


func _ready() -> void:
	collision_mask = 0
	var rectangle := RectangleShape2D.new()
	rectangle.size = size
	_shape.shape = rectangle
	add_child(_shape)
	light_mask = Glow.GROUND_LAYER
	add_child(Glow.layer(_draw_glow))
	add_child(Glow.light(Glow.SMALL, Glow.RUNE if lock == RoomPlan.NONE else key_color(lock), 0.7))
	if lock != RoomPlan.NONE:
		_block_light()
	set_closed(lock != RoomPlan.NONE)


## An der Außenkante der Mauer, passend zu den Sperren in DungeonRoomView. Türen
## sitzen mittig in der Wand, ihre Position im Raum zeigt deshalb nach außen.
func _block_light() -> void:
	var outward := position.normalized()
	var edge := outward * DungeonLayout.WALL / 2.0
	var along := outward.orthogonal() * (DungeonLayout.DOOR_WIDTH / 2.0 + DungeonLayout.WALL)
	add_child(Masonry.light_blocker([edge - along, edge + along]))


func set_closed(closed: bool) -> void:
	_shape.set_deferred("disabled", not closed)
	visible = closed


func is_closed() -> bool:
	return visible


func is_near(point: Vector2) -> bool:
	return Rect2(global_position - size / 2.0, size).grow(12.0).has_point(point)


func _draw() -> void:
	if lock == RoomPlan.NONE:
		return
	# Steinplatte vor der Öffnung
	var area := Rect2(-size / 2.0, size)
	draw_rect(area, Masonry.OUTLINE)
	draw_rect(area.grow(-1), Color("4d5674"))
	draw_rect(Rect2(area.position + Vector2(1, 1), Vector2(size.x - 2, 1)), Color("93a2b8"))
	draw_rect(Rect2(area.position + Vector2(1, size.y - 4), Vector2(size.x - 2, 3)), Color("343a55"))
	draw_rect(area.grow(-4), Color("343a55"), false, 1.0)


## Schlösser zeigen die Farbe ihres Schlüssels, Gitter sind Energiestäbe.
func _draw_glow(canvas: Node2D) -> void:
	if lock != RoomPlan.NONE:
		var tint := key_color(lock)
		canvas.draw_rect(Rect2(-size / 2.0, size).grow(-3), Color(tint, 0.8), false, 1.0)
		canvas.draw_circle(Vector2(0, -3), 4, tint)
		canvas.draw_rect(Rect2(-1.5, -1, 3, 8), tint)
		return
	var along := Vector2.RIGHT if size.x > size.y else Vector2.DOWN
	var across := Vector2(along.y, along.x) * minf(size.x, size.y) / 2.0
	for i in BARS:
		var at := along * (i - (BARS - 1) / 2.0) * 10.0
		canvas.draw_line(at - across, at + across, Color(Glow.RUNE, 0.35), 5.0)
		canvas.draw_line(at - across, at + across, Glow.RUNE, 2.0)
	canvas.draw_line(-along * size / 2.0, along * size / 2.0, Color(Glow.RUNE, 0.6), 1.0)
