class_name Mite
extends MeleeEnemy
## Splitterling: winzig und zerbrechlich, kommt im Schwarm und läuft Schlangenlinien.

const WEAVE := 0.8

var _time := 0.0


func _ready() -> void:
	super()
	# Damit nicht alle im Gleichschritt laufen und gleichzeitig beißen.
	_time = float(get_instance_id() % 7)
	_cooldown_left = spawn_delay + _time * 0.12


func _physics_process(delta: float) -> void:
	_time += delta
	super(delta)


func _decide(target: Actor) -> Vector2:
	return super(target).rotated(sin(_time * 5.0) * WEAVE)
