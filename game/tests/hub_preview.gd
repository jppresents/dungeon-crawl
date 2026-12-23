extends SceneTree
## Aufruf: ./start.sh hub keine|einige|alle [Ordner]
## Startet die Hub-Welt mit so vielen erspielten Waffen, ohne den Spielstand anzufassen.
## Mit Ordner wird stattdessen je ein Bild von Hof, Waffenraum und Tier-Auswahl gespeichert.

const SCENE := "res://levels/hub/hub.tscn"
## So viele Siege stecken im jeweiligen Stand.
const STATES: Array[String] = ["keine", "einige", "alle"]
const SECONDS := 0.6


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in STATES:
		printerr("Möglich sind: ", ", ".join(STATES))
		quit(1)
		return
	# Erst laden, sonst ersetzt das Laden den Stand gleich wieder.
	SaveGame.clear_run()
	SaveGame.progress = _progress(args[0])
	if args[0] == "einige":
		var run := DungeonRun.new(DungeonGenerator.generate(Dungeon.CONFIG, 7, 3))
		run.weapon = WeaponRoster.WEAPONS[&"spear"]
		SaveGame.store_run(run)
	change_scene_to_file(SCENE)
	await scene_changed
	if args.size() > 1:
		await _photograph(args[1].path_join(args[0]))
		quit()


static func _progress(state: String) -> Progress:
	if state == "alle":
		var all := Progress.everything_unlocked()
		for i in 2:
			all.win(20, WeaponRoster.first())
		return all
	var progress := Progress.new()
	if state == "einige":
		for tier in [1, 2, 3]:
			progress.win(tier, WeaponRoster.first())
		progress.win(1, WeaponRoster.WEAPONS[&"daggers"])
		progress.weapon = WeaponRoster.WEAPONS[&"daggers"]
	return progress


func _photograph(prefix: String) -> void:
	var hub: Hub = current_scene
	await create_timer(SECONDS).timeout
	await _save(prefix + "_hof.png")
	hub.player.global_position = Hub.DUMMY + Vector2(26, 2)
	hub.player.facing = Vector2.LEFT
	hub.player.reset_physics_interpolation()
	hub.camera.global_position = hub.player.global_position
	hub.camera.reset_physics_interpolation()
	await create_timer(SECONDS).timeout
	hub.player.press_attack()
	await create_timer(SECONDS / 2.0).timeout
	await _save(prefix + "_waffenraum.png")
	# Neben die zweite Waffe, damit Name und XP zu sehen sind.
	hub.player.global_position = hub.stands[1].global_position + Vector2(0, 20)
	hub.player.reset_physics_interpolation()
	await create_timer(SECONDS * 2.0).timeout
	await _save(prefix + "_waffe.png")
	hub.menu.open()
	await _save(prefix + "_auswahl.png")
	paused = false


func _save(path: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
