class_name Door
extends StaticBody2D
## Versperrt eine Türöffnung: als Gitter während eines Kampfes oder als Schloss.

const KEY_COLORS: Array[Color] = [
	Color("ffd166"), Color("06d6a0"), Color("ef8ad8"), Color("7cc6fe")]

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
	set_closed(lock != RoomPlan.NONE)


func set_closed(closed: bool) -> void:
	_shape.set_deferred("disabled", not closed)
	visible = closed


func is_closed() -> bool:
	return visible


func is_near(point: Vector2) -> bool:
	return Rect2(global_position - size / 2.0, size).grow(12.0).has_point(point)


func _draw() -> void:
	var area := Rect2(-size / 2.0, size)
	if lock != RoomPlan.NONE:
		draw_rect(area, Color("5b4636"))
		draw_rect(area.grow(-2), key_color(lock), false, 2.0)
		draw_circle(Vector2(0, -2), 4, key_color(lock))
		draw_rect(Rect2(-1.5, 0, 3, 7), key_color(lock))
		return
	draw_rect(area, Color(0, 0, 0, 0.5))
	var along := Vector2.RIGHT if size.x > size.y else Vector2.DOWN
	var across := Vector2(along.y, along.x) * minf(size.x, size.y) / 2.0
	for i in range(-2, 3):
		var at := along * i * 10.0
		draw_line(at - across, at + across, Color("c9ada7"), 3.0)
