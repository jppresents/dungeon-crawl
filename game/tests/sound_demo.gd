class_name SoundDemo
extends CanvasLayer
## Spielt zum Kampf die gewählten Soundvorschläge und zeigt die Auswahl an.
## Liest die Dateien direkt aus build/sounds, sie gehören nicht zum Spiel.

signal weapon_step(step: int)
signal fight_toggled

const TAKES := 3
const PLAYERS := 12
## Trifft ein Schlag mehrere Gegner zugleich, klingt er nur einmal.
const HIT_GAP := 0.04
const FADE := 0.06

var fighting := false

var _folder := ProjectSettings.globalize_path("res://").path_join("../build/sounds")
var _techniques: Array = []
var _technique := 0
var _variation := 0
## Dateien der gewählten Variation, nach Name ohne Nummer.
var _streams: Dictionary[String, Array] = {}
var _last_take: Dictionary[String, int] = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0
var _attack_player: AudioStreamPlayer
var _attack_stream: AudioStream
var _last_hit := -1.0
var _player: Player
var _panel := Node2D.new()


func load_index() -> bool:
	var path := _folder.path_join("index.json")
	if not FileAccess.file_exists(path):
		return false
	_techniques = JSON.parse_string(FileAccess.get_file_as_string(path))
	_load_variation()
	return true


func _ready() -> void:
	layer = 10
	for i in PLAYERS:
		var made := AudioStreamPlayer.new()
		add_child(made)
		_players.append(made)
	_panel.draw.connect(_draw_panel)
	add_child(_panel)


func _process(_delta: float) -> void:
	_panel.queue_redraw()


func follow(player: Player) -> void:
	_player = player
	player.attack_started.connect(_on_attack_started)
	player.landed_hit.connect(_on_landed_hit)
	player.hurt.connect(_on_hurt)
	player.dodged.connect(_stop_attack)


func select(technique: int, variation: int) -> void:
	if technique >= _techniques.size() or variation >= _techniques[technique].variations.size():
		return
	_technique = technique
	_variation = variation
	_load_variation()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_F1 and key.keycode <= KEY_F12:
		select(key.keycode - KEY_F1, _variation)
	elif key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9:
		select(_technique, key.physical_keycode - KEY_1)
	elif key.keycode == KEY_Q:
		weapon_step.emit(-1)
	elif key.keycode == KEY_E:
		weapon_step.emit(1)
	elif key.keycode == KEY_G:
		fight_toggled.emit()


func _load_variation() -> void:
	_streams.clear()
	var folder := _folder.path_join("%s/%d" % [_techniques[_technique].id, _variation + 1])
	for file in DirAccess.get_files_at(folder):
		if file.get_extension() != "wav":
			continue
		var sound := file.get_basename().rsplit("_", true, 1)[0]
		if not _streams.has(sound):
			_streams[sound] = []
		_streams[sound].append(AudioStreamWAV.load_from_file(folder.path_join(file)))


## Nie dieselbe Fassung zweimal nacheinander.
func _play(sound: String) -> AudioStreamPlayer:
	var takes: Array = _streams[sound]
	var take := posmod(_last_take.get(sound, 0) + randi_range(1, takes.size() - 1), takes.size())
	_last_take[sound] = take
	var made := _players[_next_player]
	_next_player = (_next_player + 1) % PLAYERS
	made.stream = takes[take]
	made.volume_db = 0.0
	made.pitch_scale = randf_range(0.97, 1.03)
	made.play()
	return made


func _weapon_id() -> String:
	return _player.weapon.resource_path.get_file().get_basename()


func _on_attack_started() -> void:
	_attack_player = _play("attack_" + _weapon_id())
	_attack_stream = _attack_player.stream


func _on_landed_hit(target: Actor) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if target.is_dead():
		_play("kill")
	if now - _last_hit < HIT_GAP:
		return
	_last_hit = now
	_play("hit_" + _weapon_id())


func _on_hurt() -> void:
	_stop_attack()
	_play("hurt")


## Rolle und Schaden brechen den Angriff ab, dann verstummt auch sein Klang.
func _stop_attack() -> void:
	# Der Abspieler kann inzwischen etwas anderes spielen.
	if _attack_player == null or _attack_player.stream != _attack_stream:
		return
	var fading := _attack_player
	var stream := _attack_stream
	_attack_player = null
	var tween := create_tween()
	tween.tween_property(fading, "volume_db", -50.0, FADE)
	tween.tween_callback(func() -> void:
		if fading.stream == stream:
			fading.stop())


func _draw_panel() -> void:
	if not is_instance_valid(_player):
		return
	var size := _panel.get_viewport_rect().size
	var at := Vector2(12, 56)
	for i in _techniques.size():
		_line(at, "F%d  %s" % [i + 1, _techniques[i].title], i == _technique)
		at.y += 12
	at.y += 6
	var variations: Array = _techniques[_technique].variations
	for i in variations.size():
		_line(at, "%d  %s" % [i + 1, variations[i]], i == _variation)
		at.y += 12
	at.y += 6
	_line(at, "Q/E  %s" % _player.weapon.title, true)
	at.y += 12
	_line(at, "G  %s" % ("Zielpuppen" if fighting else "Echter Kampf"), false)
	Fonts.draw_centered(_panel, Fonts.SMALL, Vector2(size.x / 2.0, size.y - 10),
		"WASD laufen   Leertaste angreifen   K rollen", Fonts.STONE)


func _line(at: Vector2, text: String, chosen: bool) -> void:
	Fonts.draw(_panel, Fonts.SMALL, at, text, Glow.GOLD if chosen else Color(Fonts.STONE, 0.6))
