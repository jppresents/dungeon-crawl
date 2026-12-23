class_name SoundPool
extends Node
## Spielt Klänge aus assets/sounds. Jeden gibt es in mehreren Fassungen:
## <Name>_<Fassung>.ogg. Wie sie entstehen, steht in docs/sound.md.

## Ein laufender Klang. Gilt nicht mehr, sobald die Stimme etwas anderes spielt.
class Playing:
	var voice: AudioStreamPlayer
	var number := 0

const FOLDER := "res://assets/sounds/"
const TAKES := 3
const VOICES := 24
const FADE := 0.07
## Darüber läuft alles außer Klängen mit Vorrang.
const BUS := &"Effekte"
## So viel leiser wird alles andere, solange ein Klang mit Vorrang läuft, in Dezibel.
const DUCK := -9.0
const DUCK_HOLD := 0.18
const DUCK_RETURN := 0.3

## Bleiben geladen, sonst läse jeder Schlag seine Datei neu.
static var _streams: Dictionary[String, AudioStream] = {}

var _voices: Array[AudioStreamPlayer] = []
var _numbers: Array[int] = []
var _next_voice := 0
var _last_take: Dictionary[String, int] = {}
## Eigene Stimme für Klänge mit Vorrang, die nimmt ihnen niemand weg.
var _urgent := AudioStreamPlayer.new()
var _duck: Tween


func _init() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		voice.bus = BUS
		_voices.append(voice)
		_numbers.append(0)
		add_child(voice)
	add_child(_urgent)


func _exit_tree() -> void:
	if _duck and _duck.is_valid():
		_duck.kill()
		_set_others(0.0)


static func stream(sound: String, take: int) -> AudioStream:
	var path := "%s%s_%d.ogg" % [FOLDER, sound, take]
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]


## Nie dieselbe Fassung zweimal nacheinander, dazu bis zu [param spread] höher oder tiefer.
func play(sound: String, pitch := 1.0, spread := 0.03) -> Playing:
	return play_stream(_next_take(sound), pitch * randf_range(1.0 - spread, 1.0 + spread))


## Für das, was der Spieler auf keinen Fall überhören darf. Alles andere wird kurz leiser.
func play_urgent(sound: String) -> void:
	_urgent.stream = _next_take(sound)
	_urgent.pitch_scale = randf_range(0.97, 1.03)
	_urgent.play()
	if _duck:
		_duck.kill()
	_set_others(DUCK)
	# Die Trefferpause bremst die Spielzeit, aber nicht den Ton.
	_duck = create_tween().set_ignore_time_scale()
	_duck.tween_interval(DUCK_HOLD)
	_duck.tween_method(_set_others, DUCK, 0.0, DUCK_RETURN)


func _set_others(volume: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), volume)


func _next_take(sound: String) -> AudioStream:
	var take: int = (_last_take.get(sound, 0) + randi_range(1, TAKES - 1)) % TAKES
	_last_take[sound] = take
	return stream(sound, take + 1)


func play_stream(wanted: AudioStream, pitch := 1.0, from := 0.0) -> Playing:
	# Lieber eine freie Stimme, sonst bricht ein langer Klang zu früh ab.
	for i in VOICES:
		_next_voice = (_next_voice + 1) % VOICES
		if not _voices[_next_voice].playing:
			break
	_numbers[_next_voice] += 1
	var result := Playing.new()
	result.voice = _voices[_next_voice]
	result.number = _numbers[_next_voice]
	result.voice.stream = wanted
	result.voice.volume_db = 0.0
	result.voice.pitch_scale = pitch
	result.voice.play(from)
	return result


func is_current(sound: Playing) -> bool:
	return sound != null and _numbers[_voices.find(sound.voice)] == sound.number


func fade_out(sound: Playing) -> void:
	if not is_current(sound) or not sound.voice.playing:
		return
	var tween := create_tween()
	tween.tween_method(func(volume: float) -> void:
		if is_current(sound):
			sound.voice.volume_db = volume, 0.0, -50.0, FADE)
	tween.tween_callback(func() -> void:
		if is_current(sound):
			sound.voice.stop())
