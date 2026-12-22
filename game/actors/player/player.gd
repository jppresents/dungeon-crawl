class_name Player
extends Actor
## Wird von außen gesteuert: move_input, attack_held, press_attack(), press_dodge().

signal dodged
## Ganz im Portal verschwunden. Bleibt so bis [method appear].
signal vanished

enum Action { NONE, ATTACK, DODGE }
enum Warp { NONE, VANISHING, GONE, APPEARING }

@export var dodge_speed := 310.0
@export var dodge_time := 0.2
## Zählt ab dem Ende der Rolle.
@export var dodge_cooldown := 2.0
@export var hurt_invulnerability := 0.7
## So lange merkt sich das Spiel eine zu frühe Eingabe.
@export var buffer_time := 0.2
## Dauer des Verschwindens und ebenso des Erscheinens.
@export var warp_time := 0.7

## Größere Sprünge zwischen zwei Paketen sind Teleporte.
const MAX_GLIDE := 60.0

var move_input := Vector2.ZERO
var attack_held := false
## Farbe des Portals, durch das der Spieler geht. Nur für die Darstellung.
var warp_color := Color.WHITE

## Farbe von Augen, Kern und Klinge. Unterscheidet im Koop die Spieler.
var glow := Glow.GOLD
var glow_bright := Glow.GOLD_BRIGHT
## Figur eines Mitspielers. Sie wird nur gezeigt, berechnet wird sie auf dessen Gerät.
var is_remote := false
## Am Boden: wie weit ein Mitspieler mit dem Aufwecken ist, von 0 bis 1.
var revive_progress := 0.0
## Zeigt am Boden, wo ein Mitspieler stehen muss. 0 heißt: Aufwecken gibt es nicht.
var revive_reach := 0.0

var _buffered := Action.NONE
var _buffer_left := 0.0
var _dodge_left := 0.0
var _cooldown_left := 0.0
var _hurt_left := 0.0
var _dodge_direction := Vector2.RIGHT
var _warp := Warp.NONE
var _warp_left := 0.0
var _warp_from := Vector2.ZERO
var _warp_center := Vector2.ZERO


## Alle Figuren im Level, eigene und die der Mitspieler.
static func all(tree: SceneTree) -> Array[Player]:
	var result: Array[Player] = []
	result.assign(tree.get_nodes_in_group("player"))
	return result


func set_glow(color: Color) -> void:
	glow = color
	glow_bright = color.lerp(Glow.GOLD_BRIGHT, 0.7)


func revive(new_health: int, protection: float) -> void:
	health = new_health
	revive_progress = 0.0
	_hurt_left = protection


func to_state() -> PlayerState:
	var state := PlayerState.new()
	state.position = global_position
	state.facing = facing
	state.health = health
	state.max_health = max_health
	state.is_dodging = is_dodging()
	state.is_hurt = is_recovering_from_hurt()
	state.warp = _warp
	state.warp_left = _warp_left
	state.warp_color = warp_color
	state.attack = AttackState.of(attack)
	state.revive_progress = revive_progress
	return state


## Zeigt einen Mitspieler zwischen zwei Paketen im Abstand von [param seconds].
func show_state(from: PlayerState, to: PlayerState, share: float, seconds: float) -> void:
	# Teleportiert: nicht quer durch den Level gleiten.
	var jumps := from.position.distance_to(to.position) > MAX_GLIDE
	global_position = from.position if jumps else from.position.lerp(to.position, share)
	if jumps:
		reset_physics_interpolation()
	velocity = Vector2.ZERO if jumps or seconds <= 0.0 else (to.position - from.position) / seconds
	facing = Vector2.from_angle(lerp_angle(from.facing.angle(), to.facing.angle(), share))
	var was_hurt := from.health < health
	max_health = from.max_health
	health = from.health
	if was_hurt:
		hurt.emit()
	_dodge_left = 1.0 if from.is_dodging else 0.0
	_hurt_left = 1.0 if from.is_hurt else 0.0
	_warp = from.warp as Warp
	_warp_left = from.warp_left
	if from.warp == to.warp:
		_warp_left = lerpf(from.warp_left, to.warp_left, share)
	warp_color = from.warp_color
	revive_progress = from.revive_progress
	if attack.follow(from.attack, attack_data):
		attack_started.emit()


func receive_hit(hit: AttackData, from: Vector2) -> bool:
	return not is_remote and super(hit, from)


func press_attack() -> void:
	_buffer(Action.ATTACK)


func press_dodge() -> void:
	_buffer(Action.DODGE)


func is_dodging() -> bool:
	return _dodge_left > 0.0


## Löst sich über [param center] auf und wird dabei dorthin gezogen.
func vanish(center: Vector2, color: Color) -> void:
	warp_color = color
	attack.cancel()
	knockback = Vector2.ZERO
	_dodge_left = 0.0
	_warp = Warp.VANISHING
	_warp_left = warp_time
	_warp_from = global_position
	_warp_center = center


## Setzt sich an der aktuellen Stelle wieder zusammen.
func appear() -> void:
	_warp = Warp.APPEARING
	_warp_left = warp_time


## Solange reagiert der Spieler auf nichts und ist unverwundbar.
func is_warping() -> bool:
	return _warp != Warp.NONE


## 0: ganz da, 1: verschwunden.
func warp_amount() -> float:
	match _warp:
		Warp.VANISHING: return 1.0 - _warp_left / warp_time
		Warp.GONE: return 1.0
		Warp.APPEARING: return _warp_left / warp_time
	return 0.0


## Wie weit die Rolle wieder bereit ist, von 0 bis 1.
func dodge_charge() -> float:
	return 1.0 - _cooldown_left / (dodge_time + dodge_cooldown)


func is_recovering_from_hurt() -> bool:
	return _hurt_left > 0.0


func is_invulnerable() -> bool:
	return is_dodging() or is_recovering_from_hurt() or is_warping()


func _physics_process(delta: float) -> void:
	if is_remote:
		attack.tick(delta)
		return
	if is_dead() and not is_warping():
		advance(Vector2.ZERO, delta)
		return
	_dodge_left = maxf(0.0, _dodge_left - delta)
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_hurt_left = maxf(0.0, _hurt_left - delta)
	_run_buffer(delta)
	# Beim Ausweichen durch Gegner hindurch, aber nie durch Wände.
	set_collision_mask_value(3, not is_dodging())
	set_collision_layer_value(2, not is_dodging())
	if is_warping():
		velocity = Vector2.ZERO
		_run_warp(delta)
		return
	advance(_wanted_velocity(), delta)


func _run_warp(delta: float) -> void:
	_warp_left = maxf(0.0, _warp_left - delta)
	if _warp == Warp.VANISHING:
		global_position = _warp_from.lerp(_warp_center, smoothstep(0.0, 0.5, warp_amount()))
	if _warp_left > 0.0:
		return
	match _warp:
		Warp.VANISHING:
			_warp = Warp.GONE
			vanished.emit()
		Warp.APPEARING:
			_warp = Warp.NONE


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
	if is_dodging() or is_warping():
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
