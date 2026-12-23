class_name CombatSounds
extends Node
## Spielt die Sounds des Kampfes. Gemeinsam für alle Level. Wie sie entstehen und wie
## man sie ändert, steht in docs/sound.md. Dateien: <Ereignis>[_<Waffe>]_<Fassung>.ogg.

const FOLDER := "res://assets/sounds/"
const TAKES := 3
const VOICES := 12
## Trifft oder besiegt ein Schlag mehrere Gegner zugleich, klingt es nur einmal.
const HIT_GAP := 0.04
## Ein Schild wehrt denselben Schlag in jedem Tick ab. Erst nach so einer Pause ist es ein neuer.
const BLOCK_GAP := 0.08
const FADE := 0.06

## Bleiben geladen, sonst läse jeder Schlag seine Datei neu.
static var _streams: Dictionary[String, AudioStream] = {}

var _player: Player
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _last_take: Dictionary[String, int] = {}
var _attack_voice: AudioStreamPlayer
var _attack_stream: AudioStream
## Spielzeit, damit die Trefferpause die Abstände nicht verfälscht.
var _time := 0.0
var _last_hit := -1.0
var _last_block := -1.0
var _last_kill := -1.0
## Wer gerade anstürmt, nach Instanznummer. Null, sobald er etwas getroffen hat.
var _rushes: Dictionary[int, AudioStreamPlayer] = {}


func _init(player: Player) -> void:
	_player = player
	player.attack_started.connect(_on_attack_started)
	player.landed_hit.connect(_on_landed_hit)
	player.hurt.connect(_on_player_hurt)
	player.stunned.connect(_play.bind("stun"))
	player.dodged.connect(_stop_attack)
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		_voices.append(voice)
		add_child(voice)


func _enter_tree() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		_listen_to(node)
	get_tree().node_added.connect(_listen_to)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_listen_to)


func _physics_process(delta: float) -> void:
	_time += delta
	for id: int in _rushes.keys():
		var charging := instance_from_id(id) as Enemy
		if charging == null or not charging.is_charging():
			_end_rush(id)
			_rushes.erase(id)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		var enemy := node as Enemy
		if enemy and enemy.is_charging() and not _rushes.has(enemy.get_instance_id()):
			_rushes[enemy.get_instance_id()] = _play("rush")


func _listen_to(node: Node) -> void:
	var enemy := node as Enemy
	if enemy and not enemy.blocked.is_connected(_on_blocked):
		enemy.blocked.connect(_on_blocked)
		enemy.stunned.connect(_play.bind("crash"))
		enemy.died.connect(_on_enemy_died)
		enemy.landed_hit.connect(func(_target: Actor) -> void: _end_rush(enemy.get_instance_id()))


static func stream(sound: String, take: int) -> AudioStream:
	var path := "%s%s_%d.ogg" % [FOLDER, sound, take]
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]


## Nie dieselbe Fassung zweimal nacheinander.
func _play(sound: String) -> AudioStreamPlayer:
	var take: int = (_last_take.get(sound, 0) + randi_range(1, TAKES - 1)) % TAKES
	_last_take[sound] = take
	# Lieber eine freie Stimme, sonst bricht ein langer Klang zu früh ab.
	for i in VOICES:
		_next_voice = (_next_voice + 1) % VOICES
		if not _voices[_next_voice].playing:
			break
	var voice := _voices[_next_voice]
	voice.stream = stream(sound, take + 1)
	voice.volume_db = 0.0
	voice.pitch_scale = randf_range(0.97, 1.03)
	voice.play()
	return voice


func _weapon() -> String:
	return _player.weapon.resource_path.get_file().get_basename()


func _on_attack_started() -> void:
	_attack_voice = _play("attack_" + _weapon())
	_attack_stream = _attack_voice.stream


func _on_landed_hit(_target: Actor) -> void:
	if _time - _last_hit >= HIT_GAP:
		_last_hit = _time
		_play("hit_" + _weapon())


## Auch wer ohne den Spieler zerfällt, etwa durch einen Kernsprenger.
func _on_enemy_died() -> void:
	if _time - _last_kill >= HIT_GAP:
		_last_kill = _time
		_play("kill")


func _on_blocked() -> void:
	if _time - _last_block >= BLOCK_GAP:
		_play("block_" + _weapon())
	_last_block = _time


## Der Ansturm verstummt beim Aufprall, auch wenn der Gegner noch weiterläuft.
func _end_rush(id: int) -> void:
	if _rushes.get(id):
		_fade_out(_rushes[id], _rushes[id].stream)
		_rushes[id] = null


func _on_player_hurt() -> void:
	_stop_attack()
	_play("hurt")


## Rolle und Schaden brechen den Angriff ab, dann verstummt auch sein Klang.
func _stop_attack() -> void:
	# Die Stimme kann inzwischen etwas anderes spielen.
	if _attack_voice and _attack_voice.playing and _attack_voice.stream == _attack_stream:
		_fade_out(_attack_voice, _attack_stream)
	_attack_voice = null


func _fade_out(voice: AudioStreamPlayer, playing: AudioStream) -> void:
	var tween := create_tween()
	tween.tween_property(voice, "volume_db", -50.0, FADE)
	tween.tween_callback(func() -> void:
		if voice.stream == playing:
			voice.stop())
