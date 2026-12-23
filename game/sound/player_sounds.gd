class_name PlayerSounds
extends Node
## Schritte, Rolle, Benommenheit und Tod des Golems, dazu seine Pfeile an der Wand.

## Nach so vielen Pixeln setzt der nächste Fuß auf, passend zur Laufbewegung.
const STEP_DISTANCE := PI / ActorView.STRIDE

var _player: Player
var _pool: SoundPool
var _walked := 0.0


func _init(player: Player, pool: SoundPool) -> void:
	_player = player
	_pool = pool
	player.dodged.connect(pool.play.bind("roll"))
	player.stunned.connect(pool.play.bind("stun"))
	player.died.connect(pool.play.bind("death"))


func _enter_tree() -> void:
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _physics_process(delta: float) -> void:
	var walks := _player.move_input != Vector2.ZERO and not (_player.is_dead()
		or _player.is_dodging() or _player.is_warping() or _player.is_stunned())
	if not walks:
		# Der erste Schritt kommt gleich nach dem Loslaufen.
		_walked = STEP_DISTANCE * 0.6
		return
	_walked += _player.velocity.length() * delta
	if _walked >= STEP_DISTANCE:
		_walked -= STEP_DISTANCE
		_pool.play("run" if _player.is_sprinting() else "step", 1.0, 0.04)


func _on_node_added(node: Node) -> void:
	var arrow := node as Projectile
	if arrow and arrow.shooter == _player:
		arrow.hit_wall.connect(_pool.play.bind("plink"))
