class_name EnemySoundDemo
extends CanvasLayer
## Spielt zu den Angriffen der Gegner die gewählten Vorschläge und zeigt die Auswahl an.
## Liest die Dateien direkt aus build/sounds, sie gehören nicht zum Spiel.

signal enemy_step(step: int)

const VOICES := 16
const FADE := 0.08
## So lang ist der Klang des Aufladens. Er endet genau beim Schlag.
const CHARGE := 1.2
## Welcher Klang zu welchem Gegner gehört, nach dem Ordner seiner Szene.
const ACTIONS: Dictionary[String, String] = {
	"melee": "swing", "shield_bearer": "swing", "sleeper": "swing", "splitter": "swing",
	"mite": "bite", "ranged": "shot", "mortar": "lob", "beamer": "beam", "orbiter": "dash",
	"charger": "rush", "jumper": "slam", "stomper": "slam", "burrower": "slam",
	"summoner": "summon", "bomber": "blast",
}
## Dasselbe für die Fähigkeiten der Bosse.
const SKILL_ACTIONS: Dictionary[StringName, String] = {
	&"shield": "swing", &"fist": "swing", &"shot": "shot", &"mortar": "lob", &"beam": "beam",
	&"dash": "dash", &"charge": "rush", &"jump": "slam", &"wave": "slam", &"burrow": "slam",
	&"burst": "slam", &"summon": "summon",
}
## Diese klingen nur, solange der Angriff läuft.
const SUSTAINED: Array[String] = ["beam"]
## Ist schon im Spiel, die Demo spielt nur das Aufladen davor.
const DECIDED: Array[String] = ["rush"]
## So viele Sekunden vor dem Schlag beginnen Klänge, die erst anschwellen.
const LEAD: Dictionary[String, float] = {"swing": 0.09, "bite": 0.035, "dash": 0.03}
const BOSS_PITCH := 0.85

var title := ""

var _folder := ProjectSettings.globalize_path("res://").path_join("../build/sounds")
var _sets: Array = []
var _set := 0
var _variation := 0
var _streams: Dictionary[String, Array] = {}
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
## Je Gegner (Instanznummer) die Phase im letzten Tick und die Stimmen seines Angriffs.
var _phases: Dictionary[int, AttackRunner.Phase] = {}
var _charging: Dictionary[int, AudioStreamPlayer] = {}
var _sustained: Dictionary[int, AudioStreamPlayer] = {}
## Wessen laufender Schlag schon zu hören war.
var _struck: Dictionary[int, bool] = {}
var _panel := Node2D.new()


func load_index() -> bool:
	var path := _folder.path_join("index.json")
	if not FileAccess.file_exists(path):
		return false
	_sets = JSON.parse_string(FileAccess.get_file_as_string(path))
	select(0, 1)
	return true


func select(wanted_set: int, variation: int) -> void:
	if wanted_set >= _sets.size() or variation >= _sets[wanted_set].variations.size():
		return
	_set = wanted_set
	_variation = variation
	_streams.clear()
	var folder := _folder.path_join("%d/%d" % [_set + 1, _variation + 1])
	for file in DirAccess.get_files_at(folder):
		var sound := file.get_slice("_", 0)
		if not _streams.has(sound):
			_streams[sound] = []
		_streams[sound].append(AudioStreamWAV.load_from_file(folder.path_join(file)))


func _ready() -> void:
	layer = 10
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	get_tree().node_added.connect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is MortarShell:
		var id := node.get_instance_id()
		get_tree().create_timer((node as MortarShell).flight_time, false, true).timeout.connect(func() -> void:
			if is_instance_id_valid(id):
				_play("blast", randf_range(1.05, 1.15)))


func _physics_process(_delta: float) -> void:
	for id: int in _phases.keys():
		if not is_instance_id_valid(id):
			_phases.erase(id)
			_struck.erase(id)
			_fade(_charging, id)
			_fade(_sustained, id)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is Enemy:
			_follow(node)
	_panel.queue_redraw()


func _follow(enemy: Enemy) -> void:
	var id := enemy.get_instance_id()
	var phase := enemy.attack.phase
	var before: AttackRunner.Phase = _phases.get(id, AttackRunner.Phase.NONE)
	_phases[id] = phase
	var action := action_of(enemy)
	if phase == AttackRunner.Phase.NONE and not (enemy is Bomber and (enemy as Bomber).has_exploded):
		_struck.erase(id)
	if action.is_empty():
		_fade(_charging, id)
		_fade(_sustained, id)
		return
	var pitch := randf_range(0.95, 1.05) * (BOSS_PITCH if enemy is Boss else 1.0)
	# Der Kernsprenger ist im selben Tick schon zerfallen.
	var has_exploded := enemy is Bomber and (enemy as Bomber).has_exploded
	var strikes := phase == AttackRunner.Phase.ACTIVE \
		or has_exploded and before == AttackRunner.Phase.WINDUP
	if phase == AttackRunner.Phase.WINDUP:
		var left := (1.0 - enemy.attack.progress()) * enemy.attack.data.windup
		strikes = left <= LEAD.get(action, 0.0)
		if before != AttackRunner.Phase.WINDUP:
			_struck.erase(id)
		if left <= CHARGE and not _charging.has(id):
			_charging[id] = _play("charge", 1.0, CHARGE - left)
	else:
		_fade(_charging, id)
	if strikes and not _struck.has(id):
		_struck[id] = true
		if action in DECIDED:
			return
		var voice := _play(action, pitch)
		if action in SUSTAINED:
			_sustained[id] = voice
	elif phase != AttackRunner.Phase.ACTIVE and not strikes:
		_fade(_sustained, id)


static func action_of(enemy: Enemy) -> String:
	if enemy is Boss:
		var skill := (enemy as Boss).current
		return SKILL_ACTIONS.get(skill.id, "") if skill else ""
	if enemy is SplitterHalf:
		return "bite"
	return ACTIONS.get(enemy.scene_file_path.get_base_dir().get_file(), "")


func _play(sound: String, pitch := 1.0, from := 0.0) -> AudioStreamPlayer:
	# Nur freie Stimmen, sonst schnitte ein neuer Klang den Dauerstrahl ab.
	for i in VOICES:
		_next_voice = (_next_voice + 1) % VOICES
		if not _voices[_next_voice].playing:
			break
	var voice := _voices[_next_voice]
	voice.stream = _streams[sound].pick_random()
	voice.volume_db = 0.0
	voice.pitch_scale = pitch
	voice.play(from)
	return voice


func _fade(voices: Dictionary[int, AudioStreamPlayer], id: int) -> void:
	if not voices.has(id):
		return
	var voice := voices[id]
	voices.erase(id)
	var playing := voice.stream
	var tween := create_tween()
	tween.tween_property(voice, "volume_db", -50.0, FADE)
	tween.tween_callback(func() -> void:
		if voice.stream == playing:
			voice.stop())


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.keycode >= KEY_F1 and key.keycode <= KEY_F12:
		select(key.keycode - KEY_F1, _variation)
	elif key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_9:
		select(_set, key.physical_keycode - KEY_1)
	elif key.keycode == KEY_Q:
		enemy_step.emit(-1)
	elif key.keycode == KEY_E:
		enemy_step.emit(1)


func _draw_panel() -> void:
	var at := Vector2(12, 56)
	for i in _sets.size():
		_line(at, "F%d  %s" % [i + 1, _sets[i].title], i == _set)
		at.y += 12
	at.y += 6
	var variations: Array = _sets[_set].variations
	for i in variations.size():
		_line(at, "%d  %s" % [i + 1, variations[i]], i == _variation)
		at.y += 12
	at.y += 6
	_line(at, "Q/E  %s" % title, true)


func _line(at: Vector2, text: String, chosen: bool) -> void:
	Fonts.draw(_panel, Fonts.SMALL, at, text, Glow.GOLD if chosen else Color(Fonts.STONE, 0.6))
