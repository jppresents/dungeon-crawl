extends SceneTree
## Aufruf: ./start.sh map [Seed] [Tier]
## Startet einen Dungeon, in dem alle Räume schon bekannt sind, mit großer Karte.
## Danach geht das Spiel normal weiter, M öffnet die Karte wieder.

const DEFAULT_TIER := 3


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	Dungeon.start_new(args[0].to_int() if args else randi_range(1, Dungeon.MAX_SEED),
		args[1].to_int() if args.size() > 1 else DEFAULT_TIER)
	for plan in Dungeon.run.layout.rooms:
		Dungeon.run.visited.append(plan.id)
	change_scene_to_file("res://levels/dungeon/dungeon.tscn")
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	# Kurz das Spiel zeigen, damit die Animation zu sehen ist.
	await create_timer(0.5).timeout
	(current_scene.get_node("Interface/Map") as DungeonMap).open()
