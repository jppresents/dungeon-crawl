class_name DungeonSounds
extends Node
## Hört auf alles, was im Dungeon passiert: Gitter, Schlösser, Fundstücke, Wellen und Portale.
## Gibt nur den Namen des Ereignisses weiter, damit die Sounddemo andere Klänge spielen kann.

## Damit das Gitter zuerst zu hören ist.
const CLEARED_DELAY := 0.35
## Mehrere Gitter bewegen sich zugleich, das klingt nur einmal.
const GAP_MSEC := 60

var _dungeon: Dungeon
var _play: Callable
var _last_played: Dictionary[String, int] = {}


## [param play] bekommt den Namen des Ereignisses. Der Dungeon muss schon aufgebaut sein.
func _init(dungeon: Dungeon, play: Callable) -> void:
	_dungeon = dungeon
	_play = play


func _enter_tree() -> void:
	_dungeon.player.weapon_changed.connect(_on_event.bind("swap"))
	_dungeon.player.warp_started.connect(func(appears: bool) -> void:
		_on_event("teleport_in" if appears else "teleport_out"))
	for door: Door in _dungeon.find_children("*", "Door", true, false):
		door.toggled.connect(func(is_closed: bool) -> void:
			var opened := "gate_open" if door.lock == RoomPlan.NONE else "unlock"
			_on_event("gate_close" if is_closed else opened))
	for pickup: Pickup in _dungeon.find_children("*", "Pickup", true, false):
		_follow_pickup(pickup)
	for room in _dungeon.rooms:
		room.wave_started.connect(func() -> void:
			if room.wave > 1:
				_on_event("wave"))
		room.cleared.connect(func() -> void:
			if room.plan.locks_in():
				get_tree().create_timer(CLEARED_DELAY, false).timeout.connect(_on_event.bind("cleared")))
	get_tree().node_added.connect(_on_node_added)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(node: Node) -> void:
	if node is Portal:
		_on_event("portal")
	elif node is Pickup:
		_follow_pickup(node)
	elif node is RewardShow:
		# Vorläufig vorhandene Klänge.
		node.health_arrived.connect(_on_event.bind("heal"))
		node.level_gained.connect(_on_event.bind("key"))
		node.weapon_shown.connect(_on_event.bind("swap"))


func _follow_pickup(pickup: Pickup) -> void:
	# Ob Schlüssel oder Kern, steht erst nach dem Hinzufügen fest.
	pickup.collected.connect(func() -> void: _on_event("heal" if pickup.heal else "key"))


func _on_event(event: String) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_played.get(event, -GAP_MSEC) >= GAP_MSEC:
		_last_played[event] = now
		_play.call(event)
