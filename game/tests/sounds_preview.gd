extends SceneTree
## Aufruf: ./start.sh sounds [Levelnummer]
## Vergleicht die Vorschläge für Dungeon-Sounds aus tools/make_sounds.py in einem echten
## Dungeon. Q und E wählt das Ereignis, F1 bis F4 die Art, 1 bis 4 die Stärke. Jeder Wechsel
## ist gleich zu hören. Beim Beenden steht die Auswahl im Terminal.
## Der Miniboss ist besiegt, damit neben dem Start schon ein Portal steht. Der Spieler
## verliert kein Leben.

## Ab hier gibt es den Miniboss.
const TIER := 3

var _demo := DungeonSoundDemo.new()


func _initialize() -> void:
	if not _demo.load_index():
		printerr("Keine Sounds gefunden. Erst python3 tools/make_sounds.py dungeon aufrufen.")
		quit(1)
		return
	root.add_child.call_deferred(_demo)
	scene_changed.connect(_set_up)
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	Dungeon.start_new(args[0].to_int() if args else randi_range(1, Dungeon.MAX_SEED), TIER)
	Dungeon.run.miniboss_beaten = true
	change_scene_to_file("res://levels/dungeon/dungeon.tscn")


func _set_up() -> void:
	var dungeon := current_scene as Dungeon
	if dungeon == null:
		return
	_demo.follow(dungeon)
	var player := dungeon.player
	# Ein Leben fehlt immer, sonst ließen sich die Kerne nicht einsammeln.
	player.health = player.max_health - 1
	player.hurt.connect(func() -> void: player.health = player.max_health - 1)
