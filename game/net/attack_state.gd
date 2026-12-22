class_name AttackState
extends RefCounted
## Stand eines Angriffs im Netzpaket, für Spieler und Gegner gleich.

const SIZE := 5

## Zählt die Angriffe einer Figur, damit keiner doppelt läuft.
var count := 0
var phase := AttackRunner.Phase.NONE
var progress := 0.0
var direction := Vector2.RIGHT


static func of(runner: AttackRunner) -> AttackState:
	var state := AttackState.new()
	state.count = runner.count
	state.phase = runner.phase
	state.progress = runner.progress()
	state.direction = runner.direction
	return state


func encode(out: StreamPeerBuffer) -> void:
	out.put_u8(count)
	out.put_u8(phase)
	Packing.put_share(out, progress)
	Packing.put_angle(out, direction.angle())


func decode(from: StreamPeerBuffer) -> void:
	count = from.get_u8()
	phase = mini(from.get_u8(), AttackRunner.Phase.size() - 1) as AttackRunner.Phase
	progress = Packing.get_share(from)
	direction = Vector2.from_angle(Packing.get_angle(from))
