class_name Door
extends StaticBody2D
## Versperrt eine Türöffnung: als Gitter während eines Kampfes oder als Schloss.

signal toggled(is_closed: bool)

const KEY_COLORS: Array[Color] = [
	Color("ffd166"), Color("06d6a0"), Color("ef8ad8"), Color("7cc6fe")]

const SLAB_H := preload("res://assets/door_h.png")
const SLAB_V := preload("res://assets/door_v.png")
const GATE_H := preload("res://assets/gate_h.png")
const GATE_V := preload("res://assets/gate_v.png")
const LOCK := preload("res://assets/lock.png")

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
	if visible != closed:
		visible = closed
		toggled.emit(closed)


func is_closed() -> bool:
	return visible


func is_near(point: Vector2) -> bool:
	return Rect2(global_position - size / 2.0, size).grow(12.0).has_point(point)


func _draw() -> void:
	if lock != RoomPlan.NONE:
		PixelArt.draw(self, SLAB_H if size.x > size.y else SLAB_V)


## Schlösser zeigen die Farbe ihres Schlüssels, Gitter sind Energiestäbe.
func _draw_glow(canvas: Node2D) -> void:
	if lock != RoomPlan.NONE:
		PixelArt.draw(canvas, LOCK, Vector2.ZERO, key_color(lock))
	else:
		PixelArt.draw(canvas, GATE_H if size.x > size.y else GATE_V, Vector2.ZERO, Glow.RUNE)
