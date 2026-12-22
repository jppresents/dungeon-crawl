class_name Player
extends Actor
## Wird von außen gesteuert: move_input, attack_held, press_attack(), press_dodge().

signal dodged

enum Action { NONE, ATTACK, DODGE }

@export var dodge_speed := 310.0
@export var dodge_time := 0.2
## Zählt ab dem Ende der Rolle.
@export var dodge_cooldown := 2.0
@export var hurt_invulnerability := 0.7
## So lange merkt sich das Spiel eine zu frühe Eingabe.
@export var buffer_time := 0.2

var move_input := Vector2.ZERO
var attack_held := false

var _buffered := Action.NONE
var _buffer_left := 0.0
var _dodge_left := 0.0
var _cooldown_left := 0.0
var _hurt_left := 0.0
var _dodge_direction := Vector2.RIGHT


func press_attack() -> void:
	_buffer(Action.ATTACK)


func press_dodge() -> void:
	_buffer(Action.DODGE)


func is_dodging() -> bool:
	return _dodge_left > 0.0


## Wie weit die Rolle wieder bereit ist, von 0 bis 1.
func dodge_charge() -> float:
	return 1.0 - _cooldown_left / (dodge_time + dodge_cooldown)


func is_recovering_from_hurt() -> bool:
	return _hurt_left > 0.0


func is_invulnerable() -> bool:
	return is_dodging() or is_recovering_from_hurt()


func _physics_process(delta: float) -> void:
	if is_dead():
		advance(Vector2.ZERO, delta)
		return
	_dodge_left = maxf(0.0, _dodge_left - delta)
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_hurt_left = maxf(0.0, _hurt_left - delta)
	_run_buffer(delta)
	# Beim Ausweichen durch Gegner hindurch, aber nie durch Wände.
	set_collision_mask_value(3, not is_dodging())
	set_collision_layer_value(2, not is_dodging())
	advance(_wanted_velocity(), delta)


func _buffer(action: Action) -> void:
	_buffered = action
	_buffer_left = buffer_time


func _run_buffer(delta: float) -> void:
	if attack_held and _buffered == Action.NONE:
		press_attack()
	if _try_action(_buffered):
		_buffered = Action.NONE
	_buffer_left -= delta
	if _buffer_left <= 0.0:
		_buffered = Action.NONE


func _try_action(action: Action) -> bool:
	if is_dodging():
		return false
	match action:
		Action.ATTACK:
			if attack.is_running():
				return false
			start_attack(AimAssist.pick_direction(
				global_position, move_input, facing, living_targets()))
			return true
		Action.DODGE:
			# Ausweichen bricht Ausholen und Erholung ab, nur nicht den Treffer selbst.
			if _cooldown_left > 0.0 or attack.phase == AttackRunner.Phase.ACTIVE:
				return false
			attack.cancel()
			_dodge_direction = move_input.normalized() if move_input else facing
			facing = _dodge_direction
			_dodge_left = dodge_time
			_cooldown_left = dodge_time + dodge_cooldown
			knockback = Vector2.ZERO
			dodged.emit()
			return true
	return false


func _wanted_velocity() -> Vector2:
	if is_dodging():
		return _dodge_direction * dodge_speed
	match attack.phase:
		AttackRunner.Phase.NONE:
			if move_input:
				facing = move_input.normalized()
			return move_input * speed
		AttackRunner.Phase.RECOVERY:
			return move_input * speed * 0.4
	return attack.direction * attack.data.lunge


func _on_hurt() -> void:
	_hurt_left = hurt_invulnerability
	attack.cancel()
