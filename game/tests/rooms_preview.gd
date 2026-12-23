extends SceneTree
## Aufruf: ./start.sh rooms [Vorlage] [Ordner]
## Startet mitten in einem Raum mit Innenwänden, ohne Vorlage in einem zufälligen.
## Möglich sind die Dateinamen aus levels/dungeon/templates, etwa combat_winding.
## Mit Ordner wird stattdessen von jeder Vorlage ein Bild des ganzen Raums gespeichert,
## so wie der Generator ihn gebaut hat. Mit all als Vorlage alle, sonst nur diese.

const SCENE := "res://levels/dungeon/dungeon.tscn"
const MAX_TRIES := 500
## Rand um den Raum im Bild, damit Mauern und Türen zu sehen sind.
const MARGIN := Vector2(40, 48)
## So lange läuft der Kampf vor dem Foto.
const SECONDS := 1.6

var _names: Array[String] = []


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	for template in Dungeon.CONFIG.templates:
		_names.append(template.resource_path.get_file().get_basename())
	var wanted := args[0] if args else ""
	if wanted not in _names + ["", "all"]:
		printerr("Unbekannte Vorlage. Möglich sind: ", ", ".join(_names))
		quit(1)
		return
	if args.size() < 2:
		if wanted in ["", "all"]:
			var walled := Dungeon.CONFIG.templates.filter(func(template: RoomTemplate) -> bool:
				return template.walls or template.low_walls)
			wanted = (walled.pick_random() as RoomTemplate).resource_path.get_file().get_basename()
		await _open(wanted, randi_range(1, Dungeon.MAX_SEED))
		return
	for name: String in (_names if wanted == "all" else [wanted]):
		await _open(name, 1)
		await _photograph(name, args[1])
	quit()


## Sucht ab [param first_seed] einen Level mit dieser Vorlage und stellt den Spieler hinein.
func _open(name: String, first_seed: int) -> void:
	var plan: RoomPlan
	for level_seed in range(first_seed, first_seed + MAX_TRIES):
		# Im letzten Tier kommt alles vor.
		Dungeon.start_new(level_seed, Dungeon.CONFIG.tiers.size())
		var found := Dungeon.run.layout.rooms.filter(
			func(room: RoomPlan) -> bool: return room.template_name == name)
		if found:
			plan = found[0]
			break
	var old: Variant = current_scene
	var old_id: int = old.get_instance_id() if old else 0
	change_scene_to_file(SCENE)
	while current_scene == null or current_scene.get_instance_id() == old_id \
			or not current_scene.is_node_ready():
		await process_frame
	var dungeon: Dungeon = current_scene
	print("%s: Level %d, Spiegelung %s" % [name, Dungeon.run.layout.level_seed, plan.flip])
	dungeon.player.global_position = plan.center
	dungeon.player.reset_physics_interpolation()
	dungeon.camera.global_position = plan.center
	dungeon.camera.reset_physics_interpolation()


func _photograph(name: String, folder: String) -> void:
	var dungeon: Dungeon = current_scene
	dungeon.player.max_health = 990
	dungeon.player.health = 990
	var world: SubViewport = dungeon.get_node("Screen/World")
	await create_timer(SECONDS).timeout
	paused = true
	var room := dungeon.current.plan.rect()
	dungeon._screen.set_process(false)
	world.size = Vector2i(room.size + MARGIN * 2.0)
	world.canvas_transform = Transform2D(0.0, MARGIN - room.position)
	dungeon.camera.enabled = false
	world.canvas_transform = Transform2D(0.0, MARGIN - room.position)
	for i in 3:
		await RenderingServer.frame_post_draw
	world.get_texture().get_image().save_png(folder.path_join(name + ".png"))
	paused = false
