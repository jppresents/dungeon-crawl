class_name TouchControls
extends Node2D
## Links ein schwebender Joystick, rechts Angriff und Ausweichen, über dem Angriff die
## Spezialfähigkeit.
## Tastatur und Gamepad laufen über die Aktionen in den Projekteinstellungen.

signal attack_pressed
signal dodge_pressed
signal special_pressed

const ATTACK := preload("res://assets/touch_attack.png")
const DODGE := preload("res://assets/touch_dodge.png")
const STICK := preload("res://assets/touch_stick.png")
const KNOB := preload("res://assets/touch_knob.png")
const CHARGE := preload("res://assets/touch_charge.png")
const CHARGE_STEPS := 32
const STICK_RADIUS := 30.0
const DEAD_ZONE := 0.2
## Ab diesem Ausschlag läuft die Figur mit vollem Tempo.
const FULL_SPEED_AT := 0.7
const DODGE_TOUCH_RADIUS := 30.0
const SPECIAL_TOUCH_RADIUS := 28.0
const NO_FINGER := -1

## Von 0 bis 1, füllt den Rollen-Knopf wieder auf.
var dodge_charge := 1.0:
	set(value):
		if value != dodge_charge:
			dodge_charge = value
			queue_redraw()

## Beim Rennen steht das auch auf dem Knopf.
var sprinting := false:
	set(value):
		if value != sprinting:
			sprinting = value
			queue_redraw()

## Höchste geladene Stufe der Spezialfähigkeit, 0 heißt noch keine.
var special_stage := 0:
	set(value):
		if value != special_stage:
			special_stage = value
			queue_redraw()

## Stufen, die die Waffe insgesamt hat.
var special_stages := 2

## Von 0 bis 1, so weit ist die nächste Stufe geladen.
var special_progress := 0.0:
	set(value):
		if value != special_progress:
			special_progress = value
			queue_redraw()

var _stick_finger := NO_FINGER
var _attack_finger := NO_FINGER
var _dodge_finger := NO_FINGER
var _origin := Vector2.ZERO
var _stick := Vector2.ZERO


func get_move() -> Vector2:
	if _stick_finger == NO_FINGER:
		return Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var strength := clampf(inverse_lerp(DEAD_ZONE, FULL_SPEED_AT, _stick.length()), 0.0, 1.0)
	return _stick.normalized() * strength


func is_attack_held() -> bool:
	return _attack_finger != NO_FINGER or Input.is_action_pressed("attack")


func is_dodge_held() -> bool:
	return _dodge_finger != NO_FINGER or Input.is_action_pressed("dodge")


func attack_center() -> Vector2:
	return get_viewport_rect().size - Vector2(52, 50)


func dodge_center() -> Vector2:
	return get_viewport_rect().size - Vector2(112, 34)


func special_center() -> Vector2:
	return get_viewport_rect().size - Vector2(52, 108)


## Zeigt an, was [param player] geladen und zur Verfügung hat.
func show_state(player: Player) -> void:
	dodge_charge = player.dodge_charge()
	sprinting = player.is_sprinting()
	special_stages = player.weapon.special.power_needed.size()
	special_stage = player.special_stage()
	special_progress = player.stage_progress()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			_drag_stick(event.position)
	elif event.is_action_pressed("attack"):
		attack_pressed.emit()
	elif event.is_action_pressed("dodge"):
		dodge_pressed.emit()
	elif event.is_action_pressed("special"):
		special_pressed.emit()


func _notification(what: int) -> void:
	# Bei Pause und App-Wechsel kommt oft kein Loslassen an.
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			_release(_stick_finger)
			_release(_attack_finger)
			_release(_dodge_finger)


func _press(finger: int, at: Vector2) -> void:
	if at.x < get_viewport_rect().size.x / 2.0:
		if _stick_finger == NO_FINGER:
			_stick_finger = finger
			_origin = at
	elif at.distance_to(dodge_center()) <= DODGE_TOUCH_RADIUS:
		_dodge_finger = finger
		dodge_pressed.emit()
	elif special_stage > 0 and at.distance_to(special_center()) <= SPECIAL_TOUCH_RADIUS:
		special_pressed.emit()
	else:
		# Der Rest der rechten Hälfte ist Angriff, damit man blind trifft.
		_attack_finger = finger
		attack_pressed.emit()
	queue_redraw()


func _release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = NO_FINGER
		_stick = Vector2.ZERO
	if finger == _attack_finger:
		_attack_finger = NO_FINGER
	if finger == _dodge_finger:
		_dodge_finger = NO_FINGER
	queue_redraw()


## Zieht der Daumen über den Rand hinaus, wandert der Joystick mit.
func _drag_stick(at: Vector2) -> void:
	var pull := (at - _origin).limit_length(STICK_RADIUS)
	_origin = at - pull
	_stick = pull / STICK_RADIUS
	queue_redraw()


func _draw() -> void:
	var held := _attack_finger != NO_FINGER
	PixelArt.draw(self, ATTACK, attack_center(), Color(1, 0.72, 0.3, 0.6 if held else 0.35))
	_draw_dodge_button()
	_draw_special_button()
	_draw_label(attack_center(), "Angriff")
	_draw_label(dodge_center(), "Sprint" if sprinting else "Rolle")
	if _stick_finger != NO_FINGER:
		PixelArt.draw(self, STICK, _origin, Color(1, 1, 1, 0.15))
		PixelArt.draw(self, KNOB, _origin + _stick * STICK_RADIUS, Color(1, 1, 1, 0.5))


func _draw_dodge_button() -> void:
	var ready_to_dodge := dodge_charge >= 1.0
	PixelArt.draw(self, DODGE, dodge_center(), Color(0.55, 0.8, 0.9, 0.45 if ready_to_dodge else 0.12))
	if not ready_to_dodge:
		PixelArt.draw_cell(self, CHARGE, CHARGE_STEPS, int(dodge_charge * CHARGE_STEPS),
			dodge_center(), Color(0.55, 0.8, 0.9, 0.8))


## Der Ring füllt sich einmal je Stufe, die Punkte zählen die geladenen.
func _draw_special_button() -> void:
	var at := special_center()
	var is_full := special_stage == special_stages
	var strength := 0.12
	if special_stage > 0:
		strength = 0.75 if is_full else 0.4
	PixelArt.draw(self, DODGE, at, Color(Glow.GOLD, strength))
	if not is_full:
		PixelArt.draw_cell(self, CHARGE, CHARGE_STEPS, int(special_progress * CHARGE_STEPS), at,
			Color(Glow.GOLD_BRIGHT if special_stage else Glow.GOLD, 0.9))
	_draw_label(at - Vector2(0, 2), "Spezial")
	for i in special_stages:
		var corner := at + Vector2((i - (special_stages - 1) / 2.0) * 7.0 - 2.0, 6.0)
		draw_rect(Rect2(corner.round(), Vector2(4, 4)), Color(Color.WHITE, 1.0 if i < special_stage else 0.3))


func _draw_label(center: Vector2, text: String) -> void:
	Fonts.draw_centered(self, Fonts.SMALL, center + Vector2(0, 4), text, Glow.GOLD_BRIGHT)
