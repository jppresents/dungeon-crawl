class_name EnemySounds
extends Node
## Spielt, was Gegner und Bosse tun: Aufladen, Zuschlagen, Ansturm, Springen und so weiter.
## Liest jeden Tick nur ihren Zustand aus. Bosse haben eigene, größere Fassungen.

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
## Diese klingen nur, solange der Schlag läuft. Der Ansturm verstummt schon beim Treffer.
const SUSTAINED: Array[String] = ["beam", "rush"]
## So viele Sekunden vor dem Schlag beginnen Klänge, die erst anschwellen.
const LEAD: Dictionary[String, float] = {"swing": 0.09, "bite": 0.035, "dash": 0.03}
const BOSS_PITCH := 0.85
## Tun mehrere Gegner dasselbe zugleich, klingt es nur einmal.
const GAP := 0.05
## Schutzbänder reißen oft kurz ab und spannen sich neu.
const WARD_GAP := 2.0

## Was zuletzt über einen Gegner bekannt war.
class Track:
	var phase := AttackRunner.Phase.NONE
	var charge: SoundPool.Playing
	var sustained: SoundPool.Playing
	var has_struck := false
	var was_hidden := false
	var warded_at := -INF

var _pool: SoundPool
var _tracks: Dictionary[int, Track] = {}
var _time := 0.0
var _last_played: Dictionary[String, float] = {}


func _init(pool: SoundPool) -> void:
	_pool = pool


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _physics_process(delta: float) -> void:
	_time += delta
	for id: int in _tracks.keys():
		if not is_instance_id_valid(id):
			_silence(_tracks[id])
			_tracks.erase(id)
	for node in get_tree().get_nodes_in_group(&"enemies"):
		if node is Enemy:
			_follow(node)


func _follow(enemy: Enemy) -> void:
	var id := enemy.get_instance_id()
	if not _tracks.has(id):
		_tracks[id] = _meet(enemy)
	var track := _tracks[id]
	var is_hidden := enemy.is_hidden()
	if is_hidden and not track.was_hidden:
		var is_jump := enemy is Jumper or enemy is Boss and (enemy as Boss).is_using(&"jump")
		if is_jump:
			_play(enemy, "jump")
		elif enemy is Burrower or enemy is Boss and (enemy as Boss).is_using(&"burrow"):
			_play(enemy, "dig")
	track.was_hidden = is_hidden
	if enemy is Warden and (enemy as Warden).links:
		if _time - track.warded_at > WARD_GAP:
			_play(enemy, "ward")
		track.warded_at = _time
	_follow_attack(enemy, track)


func _meet(enemy: Enemy) -> Track:
	var track := Track.new()
	track.was_hidden = enemy.is_hidden()
	enemy.stunned.connect(_pool.play.bind("crash"))
	enemy.landed_hit.connect(func(_target: Actor) -> void:
		if action_of(enemy) == "rush":
			_pool.fade_out(track.sustained))
	# Wer in einem anderen Raum wartet, war schon immer da.
	if enemy.is_physics_processing() and not enemy.is_dead():
		_play(enemy, "spawn")
	return track


func _follow_attack(enemy: Enemy, track: Track) -> void:
	var phase := enemy.attack.phase
	var before := track.phase
	track.phase = phase
	var action := action_of(enemy)
	# Der Kernsprenger ist im selben Tick schon zerfallen.
	var has_exploded := enemy is Bomber and (enemy as Bomber).has_exploded
	if action.is_empty() or phase == AttackRunner.Phase.NONE and not has_exploded:
		_silence(track)
		track.has_struck = false
		return
	var strikes := phase == AttackRunner.Phase.ACTIVE or has_exploded
	if phase == AttackRunner.Phase.WINDUP:
		var left := (1.0 - enemy.attack.progress()) * enemy.attack.data.windup
		strikes = left <= LEAD.get(action, 0.0)
		if before != AttackRunner.Phase.WINDUP:
			track.has_struck = false
			if enemy is Sleeper:
				_play(enemy, "wake")
		if left <= CHARGE and track.charge == null:
			track.charge = _pool.play_stream(
				SoundPool.stream(_prefix(enemy) + "charge", randi_range(1, SoundPool.TAKES)), 1.0, CHARGE - left)
	else:
		_pool.fade_out(track.charge)
		track.charge = null
	if strikes and not track.has_struck:
		track.has_struck = true
		var playing := _pool.play("rush") if action == "rush" else _play(enemy, action)
		if action in SUSTAINED:
			track.sustained = playing
	elif not strikes:
		_pool.fade_out(track.sustained)
		track.sustained = null


func _silence(track: Track) -> void:
	_pool.fade_out(track.charge)
	_pool.fade_out(track.sustained)
	track.charge = null
	track.sustained = null


static func action_of(enemy: Enemy) -> String:
	if enemy is Boss:
		var skill := (enemy as Boss).current
		return SKILL_ACTIONS.get(skill.id, "") if skill else ""
	if enemy is SplitterHalf:
		return "bite"
	return ACTIONS.get(enemy.scene_file_path.get_base_dir().get_file(), "")


static func _prefix(enemy: Enemy) -> String:
	return "boss_" if enemy is Boss else "enemy_"


func _play(enemy: Enemy, sound: String) -> SoundPool.Playing:
	var full := _prefix(enemy) + sound
	if _time - _last_played.get(full, -1.0) < GAP and sound not in SUSTAINED:
		return null
	_last_played[full] = _time
	return _pool.play(full, BOSS_PITCH if enemy is Boss else 1.0, 0.05)


func _on_node_added(node: Node) -> void:
	var shell := node as MortarShell
	if shell:
		shell.landed.connect(func() -> void:
			var full := "enemy_blast"
			if _time - _last_played.get(full, -1.0) >= GAP:
				_last_played[full] = _time
				_pool.play(full, 1.1, 0.05))
