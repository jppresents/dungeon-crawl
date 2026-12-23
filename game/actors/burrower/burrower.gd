class_name Burrower
extends Enemy
## Wühler: unter der Erde unangreifbar, nur ein Erdhügel verrät ihn. Bricht neben
## dem Spieler hervor und ist danach eine Weile offen.

@export var emerge_distance := 16.0

var _surface_mask := 0


func _ready() -> void:
	super()
	_surface_mask = collision_mask


func is_hidden() -> bool:
	if is_dead() or is_stunned():
		return false
	return attack.phase == AttackRunner.Phase.WINDUP \
		or not attack.is_running() and _cooldown_left <= 0.0


func _physics_process(delta: float) -> void:
	collision_mask = _surface_mask & ~ACTOR_LAYERS if is_hidden() else _surface_mask
	collision_layer = 0 if is_hidden() else 4
	super(delta)


func _decide(target: Actor) -> Vector2:
	if _cooldown_left > 0.0:
		return Vector2.ZERO
	if global_position.distance_to(target.global_position) <= emerge_distance:
		start_attack(facing)
		return Vector2.ZERO
	return approach(target.global_position) * speed
