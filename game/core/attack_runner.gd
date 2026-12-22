class_name AttackRunner
extends RefCounted
## Führt einen Angriff durch seine Phasen. Bestimmt allein, wann er trifft.

enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

var phase := Phase.NONE
var data: AttackData
var direction := Vector2.RIGHT

var _elapsed := 0.0
var _already_hit: Array[Actor] = []


func start(new_data: AttackData, new_direction: Vector2) -> void:
	data = new_data
	direction = new_direction
	phase = Phase.WINDUP
	_elapsed = 0.0
	_already_hit.clear()


func cancel() -> void:
	phase = Phase.NONE


## Beendet den Treffer vorzeitig, die Erholung folgt trotzdem.
func finish() -> void:
	phase = Phase.RECOVERY
	_elapsed = 0.0


func is_running() -> bool:
	return phase != Phase.NONE


## Fortschritt der aktuellen Phase von 0 bis 1, für die Darstellung.
func progress() -> float:
	return clampf(_elapsed / _duration(), 0.0, 1.0) if is_running() else 0.0


func tick(delta: float) -> void:
	if not is_running():
		return
	_elapsed += delta
	if _elapsed >= _duration():
		_elapsed -= _duration()
		phase = Phase.NONE if phase == Phase.RECOVERY else (phase + 1) as Phase


## Trifft jedes Ziel höchstens einmal pro Angriff. Gibt die Getroffenen zurück.
func strike(origin: Vector2, targets: Array[Actor]) -> Array[Actor]:
	var struck: Array[Actor] = []
	if phase != Phase.ACTIVE or data.is_ranged():
		return struck
	for target in targets:
		if target in _already_hit:
			continue
		if data.covers(origin, direction, target.global_position, target.radius) \
				and target.receive_hit(data, origin):
			_already_hit.append(target)
			struck.append(target)
	return struck


func _duration() -> float:
	match phase:
		Phase.WINDUP: return maxf(data.windup, 0.001)
		Phase.ACTIVE: return maxf(data.active, 0.001)
		_: return maxf(data.recovery, 0.001)
