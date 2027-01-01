class_name CombatSounds
extends Node
## Spielt die Sounds von Waffen, Treffern und Zerfall. Die Klänge der Figuren selbst
## stehen in PlayerSounds und EnemySounds. Gemeinsam für alle Level.

## Trifft oder besiegt ein Schlag mehrere Gegner zugleich, klingt es nur einmal.
const HIT_GAP := 0.04
## Ein Schild wehrt denselben Schlag in jedem Tick ab. Erst nach so einer Pause ist es ein neuer.
const BLOCK_GAP := 0.08

var pool := SoundPool.new()

var _player: Player
var _attack: SoundPool.Playing
## Spielzeit, damit die Trefferpause die Abstände nicht verfälscht.
var _time := 0.0
var _last_hit := -1.0
var _last_block := -1.0
var _last_kill := -1.0


func _init(player: Player) -> void:
	_player = player
	player.attack_started.connect(func() -> void: _attack = pool.play("attack_" + _weapon()))
	player.landed_hit.connect(_on_landed_hit)
	player.hurt.connect(_on_player_hurt)
	player.dodged.connect(_stop_attack)
	player.stage_reached.connect(func(stage: int) -> void: pool.play("power", 1.0 + 0.2 * (stage - 1), 0.0))
	player.special_started.connect(func(_stage: int) -> void:
		_stop_attack()
		pool.play("special"))
	player.special_sound.connect(func(sound: String) -> void: pool.play(sound))
	add_child(pool)
	add_child(PlayerSounds.new(player, pool))
	add_child(EnemySounds.new(pool))


func _enter_tree() -> void:
	for node in get_tree().get_nodes_in_group(&"enemies"):
		_listen_to(node)
	get_tree().node_added.connect(_listen_to)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_listen_to)


func _physics_process(delta: float) -> void:
	_time += delta


func _listen_to(node: Node) -> void:
	var enemy := node as Enemy
	if enemy and not enemy.blocked.is_connected(_on_blocked):
		enemy.blocked.connect(_on_blocked)
		enemy.died.connect(_on_enemy_died)


func _weapon() -> String:
	return _player.weapon.resource_path.get_file().get_basename()


func _on_landed_hit(_target: Actor) -> void:
	if _time - _last_hit >= HIT_GAP:
		_last_hit = _time
		pool.play("hit_" + _weapon())


## Auch wer ohne den Spieler zerfällt, etwa durch einen Kernsprenger.
func _on_enemy_died() -> void:
	if _time - _last_kill >= HIT_GAP:
		_last_kill = _time
		pool.play("kill")


func _on_blocked() -> void:
	if _time - _last_block >= BLOCK_GAP:
		pool.play("block_" + _weapon())
	_last_block = _time


func _on_player_hurt() -> void:
	_stop_attack()
	pool.play_urgent("hurt")


## Rolle und Schaden brechen den Angriff ab, dann verstummt auch sein Klang.
func _stop_attack() -> void:
	pool.fade_out(_attack)
	_attack = null
