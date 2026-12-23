extends SceneTree
## Aufruf: ./start.sh reward [Tier] [Ordner]
## Startet im Raum des Endbosses, der gleich zerfällt, und zeigt so die Belohnung. Man hat
## vorher jedes Tier davor einmal mit dem Schwert geschafft.
## Mit Ordner werden stattdessen Bilder vom ganzen Ablauf gespeichert.

const FRAMES_PER_IMAGE := 4
const MAX_IMAGES := 200


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var tier := clampi(args[0].to_int(), 1, Dungeon.CONFIG.tiers.size()) if args else 1
	for before in range(1, tier):
		SaveGame.win(before, WeaponRoster.first())
	Dungeon.start_new(1, tier)
	change_scene_to_file("res://levels/dungeon/dungeon.tscn")
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	var dungeon: Dungeon = current_scene
	var plan := Dungeon.run.layout.first_of(RoomTemplate.Kind.BOSS)
	dungeon.player.global_position = plan.center + Vector2(-30, 30)
	dungeon.player.reset_physics_interpolation()
	dungeon.camera.global_position = dungeon.player.global_position
	dungeon.camera.reset_physics_interpolation()
	# Angeschlagen, damit auch die Heilung zu sehen ist.
	dungeon.player.health = dungeon.player.max_health / 3
	var room := dungeon.rooms[plan.id]
	while not room.is_cleared:
		await physics_frame
		for enemy: Variant in room._enemies:
			if is_instance_valid(enemy) and not enemy.is_dead():
				enemy.shatter()
	if args.size() > 1:
		await _photograph(dungeon, args[1])
		quit()


func _photograph(dungeon: Dungeon, folder: String) -> void:
	for i in MAX_IMAGES:
		for frame in FRAMES_PER_IMAGE:
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join("%03d.png" % i))
		if dungeon.find_children("*", "RewardShow", true, false).is_empty():
			return
