class_name WeaponPickup
extends Node2D
## Waffe am Boden. Drüberlaufen tauscht sie gegen die getragene, die dann hier liegt.
## Erst nach dem Weggehen lässt sich wieder tauschen, sonst ginge es endlos hin und her.

const REACH := 14.0
const LEAVE_DISTANCE := 24.0
## Ab hier steht der Name darunter.
const NAME_DISTANCE := 40.0
const ICON_ANGLE := -PI / 4.0

var weapon: WeaponData
var player: Player

var _armed := true
var _time := 0.0
var _icon: Node2D
var _label: Node2D


func _ready() -> void:
	add_child(Glow.layer(_draw_shadow))
	_icon = Glow.layer(_draw_icon)
	add_child(_icon)
	_label = Glow.layer(_draw_name)
	add_child(_label)
	add_child(Glow.light(Glow.SMALL, Glow.GOLD, 0.7))


func _physics_process(_delta: float) -> void:
	var distance := global_position.distance_to(player.global_position)
	_label.visible = distance <= NAME_DISTANCE
	if distance > LEAVE_DISTANCE:
		_armed = true
	elif _armed and distance <= REACH and player.can_swap_weapon():
		_armed = false
		var dropped := player.weapon
		player.weapon = weapon
		weapon = dropped
		_icon.queue_redraw()
		_label.queue_redraw()


func _process(delta: float) -> void:
	_time += delta
	_icon.position.y = roundf(sin(_time * 3.0) * 1.5) - 4.0


func _draw_shadow(canvas: Node2D) -> void:
	PixelArt.draw_shadow(canvas, Vector2(0, 9), 9)


func _draw_icon(canvas: Node2D) -> void:
	PixelArt.draw(canvas, weapon.frame(ICON_ANGLE),
		-Vector2.from_angle(ICON_ANGLE) * weapon.center)


func _draw_name(canvas: Node2D) -> void:
	Fonts.draw_centered(canvas, Fonts.SMALL, Vector2(0, 30), weapon.title, Fonts.STONE)
