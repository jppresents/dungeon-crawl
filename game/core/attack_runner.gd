class_name AttackRunner
extends RefCounted
## Führt einen Angriff durch seine Phasen. Bestimmt allein, wann er trifft.

enum Phase { NONE, WINDUP, ACTIVE, RECOVERY }

var phase := Phase.NONE
var data: AttackData
var direction := Vector2.RIGHT
## Zählt die Angriffe, von 0 bis 255 im Kreis. Nur für das Netz.
var count := 0

var _elapsed := 0.0
var _already_hit: Array[Actor] = []


func start(new_data: AttackData, new_direction: Vector2) -> void:
	data = new_data
	direction = new_direction
	phase = Phase.WINDUP
	count = (count + 1) % 256
	_elapsed = 0.0
	_already_hit.clear()


func cancel() -> void:
	phase = Phase.NONE


## Übernimmt einen Angriff, der auf einem anderen Gerät läuft. Einmal übernommen,
## läuft er hier mit [method tick] selbst weiter, damit keine Phase verloren geht.
## Gibt zurück, ob ein neuer begonnen hat.
func follow(state: AttackState, new_data: AttackData) -> bool:
	if state.count == count:
		if state.phase == Phase.NONE:
			cancel()
		elif phase == Phase.WINDUP:
			direction = state.direction
		return false
	count = state.count
	phase = state.phase
	data = new_data
	direction = state.direction
	_elapsed = state.progress * _duration()
	_already_hit.clear()
	return is_running()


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
