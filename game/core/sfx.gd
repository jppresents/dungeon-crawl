class_name Sfx
extends Node
## Platzhalter-Sounds, beim Start berechnet. Später durch Dateien ersetzen.

const RATE := 22050

var _players := {}


func _ready() -> void:
	_add(&"swing", 0.10, 900, 300, 0.8, 0.18)
	_add(&"hit", 0.12, 320, 90, 0.5, 0.55)
	_add(&"hurt", 0.22, 200, 60, 0.35, 0.6)
	_add(&"dodge", 0.14, 300, 700, 0.9, 0.16)
	_add(&"warn", 0.12, 520, 640, 0.0, 0.14)


func play(sound: StringName) -> void:
	_players[sound].play()


func _add(sound: StringName, length: float, from_hz: float, to_hz: float,
		noise: float, volume: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(sound)
	var count := int(RATE * length)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var phase := 0.0
	for i in count:
		var t := float(i) / count
		phase += lerpf(from_hz, to_hz, t) / RATE
		var tone := 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
		var sample := lerpf(tone, rng.randf_range(-1, 1), noise) * volume * (1.0 - t) ** 2
		bytes.encode_s16(i * 2, int(sample * 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = bytes
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.max_polyphony = 3
	add_child(player)
	_players[sound] = player
