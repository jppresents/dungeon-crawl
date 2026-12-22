class_name Enemy
extends Actor
## Gemeinsames aller Gegner: Erscheinen, Stocken bei Treffern, Schlagpause, Zerfall.
## Unterklassen entscheiden in [method _decide] über Bewegung und Angriff.

@export var attack_cooldown := 0.5
@export var stagger_time := 0.22
@export var spawn_delay := 0.7
@export var corpse_time := 0.4

## Nur im Koop. Eine Puppe zeigt, was der Host berechnet: Sie entscheidet nichts,
## aber ihre Angriffe treffen die eigene Figur.
var is_puppet := false
var net_id := 0
## Schlüssel in [member DungeonRoom.ENEMIES].
var kind := &""

var _cooldown_left := 0.0
var _stagger_left := 0.0
var _corpse_left := 0.0


func _ready() -> void:
	super()
	_stagger_left = spawn_delay
	_corpse_left = corpse_time


## Rest der Zerfallszeit von 1 bis 0, für die Darstellung.
func corpse_ratio() -> float:
	return _corpse_left / corpse_time


func _physics_process(delta: float) -> void:
	if is_dead():
		collision_layer = 0
		_corpse_left -= delta
		advance(Vector2.ZERO, delta)
		if _corpse_left <= 0.0:
			queue_free()
		return
	if is_puppet:
		run_attack(delta)
		return
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_stagger_left = maxf(0.0, _stagger_left - delta)
	var was_attacking := attack.is_running()
	advance(_wanted_velocity(), delta)
	if was_attacking and not attack.is_running():
		_cooldown_left = attack_cooldown


## Puppen melden den Treffer dem Host. Hier zählt er sofort, damit er sich gut anfühlt.
func receive_hit(hit: AttackData, from: Vector2) -> bool:
	if not super(hit, from):
		return false
	if is_puppet:
		Coop.session.report_hit(net_id, hit.damage, from.angle_to_point(global_position))
	return true


func to_state() -> WorldState.EnemyState:
	var state := WorldState.EnemyState.new()
	state.id = net_id
	state.position = global_position
	state.facing = facing
	state.health = health
	state.max_health = max_health
	state.attack = AttackState.of(attack)
	return state


## Zeigt den Zustand zwischen zwei Paketen im Abstand von [param seconds].
func show_state(from: WorldState.EnemyState, to: WorldState.EnemyState, share: float,
		seconds: float) -> void:
	if is_dead():
		return
	global_position = from.position.lerp(to.position, share)
	velocity = (to.position - from.position) / seconds if seconds > 0.0 else Vector2.ZERO
	facing = Vector2.from_angle(lerp_angle(from.facing.angle(), to.facing.angle(), share))
	if attack.follow(from.attack, attack_data):
		attack_started.emit()


## Setzt das Leben auf den Stand des Hosts, abzüglich eigener Treffer unterwegs.
func set_health(value: int) -> void:
	if is_dead():
		return
	var lost := value < health
	health = maxi(0, value)
	if lost:
		hurt.emit()
	if is_dead():
		attack.cancel()
		died.emit()


func _wanted_velocity() -> Vector2:
	var target := nearest_target()
	if attack.is_running():
		if target:
			_while_attacking(target)
		var recovering := attack.phase == AttackRunner.Phase.RECOVERY
		return Vector2.ZERO if recovering else attack.direction * attack.data.lunge
	if _stagger_left > 0.0 or target == null:
		return Vector2.ZERO
	facing = global_position.direction_to(target.global_position)
	return _decide(target)


## Startet einen Angriff oder gibt die gewünschte Geschwindigkeit zurück.
func _decide(_target: Actor) -> Vector2:
	return Vector2.ZERO


func _while_attacking(_target: Actor) -> void:
	pass


func _on_hurt() -> void:
	# Ein begonnener Angriff läuft weiter, sonst wäre Dauerangriff zu stark.
	if attack.is_running():
		knockback *= 0.3
	else:
		_stagger_left = maxf(_stagger_left, stagger_time)
