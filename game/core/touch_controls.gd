class_name TouchControls
extends Node2D
## Schwebender Joystick auf der linken Hälfte, Angriff auf der rechten.
## Pfeiltasten und Leertaste funktionieren ebenfalls.

signal attack_pressed

const STICK_RADIUS := 30.0
const BUTTON_RADIUS := 26.0

var _stick_finger := -1
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO


func get_move() -> Vector2:
	if _stick_finger >= 0:
		return _stick
	return Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag and event.index == _stick_finger:
		_stick = ((event.position - _origin) / STICK_RADIUS).limit_length()
	elif event.is_action_pressed("ui_accept"):
		attack_pressed.emit()
	queue_redraw()


func _notification(what: int) -> void:
	# Bei Pause und App-Wechsel kommt oft kein Loslassen an.
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_release_stick()


func _on_touch(event: InputEventScreenTouch) -> void:
	if not event.pressed:
		if event.index == _stick_finger:
			_release_stick()
	elif event.position.x >= get_viewport_rect().size.x / 2.0:
		attack_pressed.emit()
	elif _stick_finger < 0:
		_stick_finger = event.index
		_origin = event.position


func _release_stick() -> void:
	_stick_finger = -1
	_stick = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	draw_circle(get_viewport_rect().size - Vector2(56, 52), BUTTON_RADIUS, Color(1, 0.4, 0.4, 0.6))
	if _stick_finger >= 0:
		draw_circle(_origin, STICK_RADIUS, Color(1, 1, 1, 0.2))
		draw_circle(_origin + _stick * STICK_RADIUS, 12, Color(1, 1, 1, 0.6))
