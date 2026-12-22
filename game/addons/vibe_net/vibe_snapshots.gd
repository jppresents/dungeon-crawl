class_name VibeSnapshots
extends RefCounted
## Zustände eines Mitspielers mit Zeitstempel (rein, testbar). Gezeigt wird mit etwas
## Verzögerung: so liegt meist schon der nächste Zustand vor, und dazwischen wird gemischt.
##
## Die Uhren beider Rechner sind unabhängig. Geschätzt wird der Abstand aus dem bisher
## schnellsten Paket (Empfangszeit − Sendezeit); langsamere Pakete sind nur Schwankung.

const MAX_COUNT: int = 40
## So schnell (Anteil je Paket) folgt der geschätzte Abstand, wenn das Netz langsamer wird.
const DRIFT: float = 0.01

## Verzögerung der Darstellung (ms).
var delay_ms: float = 120.0
## Ergebnis von sample().
var from: Variant
var to: Variant
var fraction: float = 0.0

var _times: Array[float] = []
var _states: Array[Variant] = []
var _offset: float = 0.0


func add(sent_ms: int, now_ms: int, state: Variant) -> void:
	var time: float = float(sent_ms)
	var offset: float = float(now_ms) - time
	if _times.is_empty():
		_offset = offset
	elif time <= _times.back():
		return
	elif offset < _offset:
		_offset = offset
	else:
		_offset += (offset - _offset) * DRIFT
	_times.append(time)
	_states.append(state)
	if _times.size() > MAX_COUNT:
		_times.pop_front()
		_states.pop_front()


## Setzt from, to und fraction für den Zeitpunkt [param now_ms]; false ohne Zustände.
## Vor dem ersten bzw. nach dem letzten Zustand steht der Mitspieler still.
func sample(now_ms: float) -> bool:
	if _times.is_empty():
		return false
	var time: float = now_ms - _offset - delay_ms
	# Alles vor dem aktuellen Abschnitt wird nicht mehr gebraucht.
	while _times.size() > 2 and _times[1] <= time:
		_times.pop_front()
		_states.pop_front()
	from = _states[0]
	if _times.size() == 1:
		to = from
		fraction = 0.0
		return true
	to = _states[1]
	fraction = clampf((time - _times[0]) / (_times[1] - _times[0]), 0.0, 1.0)
	return true
