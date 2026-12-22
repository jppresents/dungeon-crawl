class_name MeleeEnemy
extends Actor
## Läuft heran, kündigt den Schlag an, schlägt zu, erholt sich.
## Treffer unterbrechen das Heranlaufen, aber keinen begonnenen Schlag.

@export var attack_distance := 28.0
@export var attack_cooldown := 0.5
@export var stagger_time := 0.22
@export var spawn_delay := 0.7
@export var corpse_time := 0.4

var _wait_left := 0.0
var _corpse_left := 0.0


func _ready() -> void:
	super()
	_wait_left = spawn_delay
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
	var was_attacking := attack.is_running()
	advance(_decide(delta), delta)
	if was_attacking and not attack.is_running():
		_wait_left = attack_cooldown


func _decide(delta: float) -> Vector2:
	if attack.is_running():
		var recovering := attack.phase == AttackRunner.Phase.RECOVERY
		return Vector2.ZERO if recovering else attack.direction * attack.data.lunge
	_wait_left = maxf(0.0, _wait_left - delta)
	var targets := living_targets()
	if _wait_left > 0.0 or targets.is_empty():
		return Vector2.ZERO
	var offset := targets[0].global_position - global_position
	facing = offset.normalized()
	if offset.length() <= attack_distance:
		start_attack(facing)
		return Vector2.ZERO
	return facing * speed


func _on_hurt() -> void:
	if attack.is_running():
		knockback *= 0.3
	else:
		_wait_left = maxf(_wait_left, stagger_time)
