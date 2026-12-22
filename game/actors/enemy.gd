class_name Enemy
extends Actor
## Gemeinsames aller Gegner: Erscheinen, Stocken bei Treffern, Schlagpause, Zerfall.
## Unterklassen entscheiden in [method _decide] über Bewegung und Angriff.

@export var attack_cooldown := 0.5
@export var stagger_time := 0.22
@export var spawn_delay := 0.7
@export var corpse_time := 0.4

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
	_cooldown_left = maxf(0.0, _cooldown_left - delta)
	_stagger_left = maxf(0.0, _stagger_left - delta)
	var was_attacking := attack.is_running()
	advance(_wanted_velocity(), delta)
	if was_attacking and not attack.is_running():
		_cooldown_left = attack_cooldown


func _wanted_velocity() -> Vector2:
	var targets := living_targets()
	if attack.is_running():
		if targets:
			_while_attacking(targets[0])
		var recovering := attack.phase == AttackRunner.Phase.RECOVERY
		return Vector2.ZERO if recovering else attack.direction * attack.data.lunge
	if _stagger_left > 0.0 or targets.is_empty():
		return Vector2.ZERO
	facing = global_position.direction_to(targets[0].global_position)
	return _decide(targets[0])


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
