extends SceneTree
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_hub_tests.gd
## Mit -- test_name läuft nur dieser Test.
## Prüft die Hub-Welt: Waffen nehmen, Übungspuppe, Tier-Auswahl und den Weg in den Dungeon.

const SCENE := "res://levels/hub/hub.tscn"
const DIR := "user://hub_tests"
const PATH := DIR + "/save.json"

var _failures := 0
var _checks := 0
var hub: Hub
var sword := WeaponRoster.WEAPONS[&"sword"]
var daggers := WeaponRoster.WEAPONS[&"daggers"]
var spear := WeaponRoster.WEAPONS[&"spear"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for method in get_method_list():
		if method.name.begins_with("test_") and (only.is_empty() or method.name in only):
			print(method.name)
			_clean()
			SaveGame.use_file(PATH)
			await call(method.name)
	_clean()
	DirAccess.remove_absolute(DIR)
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures or not _checks else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("  FEHLER: ", what)


func until(condition: Callable, limit := 600) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return false


func _clean() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	for file in DirAccess.get_files_at(DIR):
		DirAccess.remove_absolute(DIR.path_join(file))


## Wie ein Neuladen der Seite.
func _reload() -> void:
	SaveGame.use_file(PATH)


func _open() -> void:
	paused = false
	change_scene_to_file(SCENE)
	await scene_changed
	hub = current_scene
	# Die Tests steuern den Spieler selbst, sonst überschreiben ihn die Bedienelemente.
	hub.set_physics_process(false)
	await physics_frame


## Läuft mit echter Kollision geradeaus.
func walk(goal: Vector2, limit := 600) -> bool:
	var arrived := await until(func() -> bool:
		var way := goal - hub.player.global_position
		hub.player.move_input = way.limit_length(1.0)
		return way.length() < 3.0 or paused, limit)
	hub.player.move_input = Vector2.ZERO
	return arrived


func _place(at: Vector2) -> void:
	hub.player.global_position = at
	hub.player.knockback = Vector2.ZERO


func _stand(weapon: WeaponData) -> WeaponStand:
	return hub.stands.filter(func(stand: WeaponStand) -> bool: return stand.weapon == weapon)[0]


## Schlägt zu, bis die Puppe getroffen ist, und gibt den gezeigten Schaden zurück.
func _strike() -> int:
	var damage: Array[int] = []
	var listen := func(amount: int) -> void: damage.append(amount)
	hub.dummy.struck.connect(listen)
	hub.player.press_attack()
	await until(func() -> bool: return not damage.is_empty(), 180)
	await until(func() -> bool: return not hub.player.attack.is_running(), 180)
	hub.dummy.struck.disconnect(listen)
	return damage[0] if damage.size() == 1 else -damage.size()


# --- Waffenraum ---

func test_way_to_the_armory() -> void:
	await _open()
	check(hub.player.global_position == Hub.START, "Start im Hof")
	check(await walk(Vector2(Hub.START.x, 20)), "Im Hof")
	check(await walk(Vector2(-90, 0)), "Vor dem Durchgang")
	check(await walk(Vector2(-250, 0)), "Durch den Durchgang in den Waffenraum")
	check(not await walk(Vector2(-250, 200), 180), "Die Südmauer hält auf")
	check(Hub.ARMORY.has_point(hub.player.global_position), "Noch im Raum")


func test_everything_is_reachable() -> void:
	await _open()
	var spots: Array[Vector2] = [Hub.START, Hub.PORTAL, Hub.DUMMY]
	for stand in hub.stands:
		spots.append(stand.position)
	for spot in spots:
		check(Hub.COURT.grow(-24).has_point(spot) or Hub.ARMORY.grow(-24).has_point(spot),
			"%s liegt im Raum" % spot)
		check(Hub.walls().all(func(wall: Rect2) -> bool: return not wall.grow(16).has_point(spot)),
			"%s ist frei" % spot)
	check(hub.stands.size() == WeaponRoster.WEAPONS.size(), "Ein Platz je Waffe")
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		check(weapon.outline_sprite != null, "%s hat einen Umriss" % weapon.title)


func test_missing_weapons_do_not_react() -> void:
	await _open()
	check(hub.player.weapon == sword, "Man beginnt mit dem Schwert")
	for stand in hub.stands:
		check(stand.is_unlocked() == (stand.weapon == sword), "%s frei?" % stand.weapon.title)
		_place(stand.global_position)
		for i in 5:
			await physics_frame
		check(hub.player.weapon == sword, "%s lässt sich nicht nehmen" % stand.weapon.title)


func test_taking_a_weapon_is_saved() -> void:
	SaveGame.win(1, sword)
	await _open()
	var stand := _stand(daggers)
	check(stand.is_available(), "Dolche liegen bereit")
	_place(stand.global_position + Vector2(0, 40))
	check(await walk(stand.global_position), "Zu den Dolchen gelaufen")
	check(hub.player.weapon == daggers, "Dolche in der Hand")
	check(not stand.is_available() and _stand(sword).is_available(), "Schwert liegt wieder da")
	for i in 30:
		await physics_frame
	check(hub.player.weapon == daggers, "Stehen bleiben tauscht nicht zurück")
	_reload()
	check(SaveGame.progress.weapon == daggers, "Wahl ist gespeichert")
	await _open()
	check(hub.player.weapon == daggers, "Nach dem Neuladen wieder Dolche")


func test_progress_on_stands() -> void:
	SaveGame.win(1, sword)
	await _open()
	var stand := _stand(sword)
	check(stand._status() == "1/2 XP" and is_equal_approx(stand._level_share(), 0.5), "Halb zu Level 1")
	SaveGame.win(4, sword)
	# 5 XP: Level 1 und 2 kosten je 2.
	check(stand._status() == "1/3 XP", "Rest zählt zum nächsten Level")
	for i in 11:
		SaveGame.win(20, sword)
	check(stand._level_share() == 1.0 and stand._status() == "Höchstes Level", "Level 20 ist voll")


# --- Übungspuppe ---

func test_dummy_shows_damage_and_survives() -> void:
	await _open()
	_place(Hub.DUMMY + Vector2(26, 0))
	check(await _strike() == 10, "Schwert auf Level 0 macht 10")
	check(root.find_children("*", "DamageNumber", true, false).size() == 1, "Zahl erscheint")
	check(await until(func() -> bool:
		return root.find_children("*", "DamageNumber", true, false).is_empty()), "Zahl verschwindet")
	for i in 11:
		SaveGame.win(20, sword)
	await _open()
	check(hub.player.health == SaveGame.progress.max_health(), "HP aus dem Spielstand")
	_place(Hub.DUMMY + Vector2(26, 0))
	check(await _strike() == 30, "Schwert auf Level 20 macht 30")
	check(sword.attack.damage == 10, "Die geteilten Daten bleiben unverändert")
	for i in 5:
		await _strike()
	check(not hub.dummy.is_dead() and hub.dummy.global_position == Hub.DUMMY, "Puppe steht noch")


func test_every_weapon_hits_the_dummy() -> void:
	for i in WeaponRoster.WEAPONS.size():
		SaveGame.win(1, sword)
	await _open()
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		hub.player.weapon = weapon
		_place(Hub.DUMMY + Vector2(28, 0))
		var expected := roundi(weapon.attack.damage * SaveGame.progress.damage_factor(weapon))
		check(await _strike() == expected, "%s macht %d" % [weapon.title, expected])


func test_nobody_dies_from_running_into_the_dummy() -> void:
	await _open()
	for i in 8:
		hub.player.receive_hit(AttackData.new(), Hub.DUMMY)
		await until(func() -> bool: return not hub.player.is_invulnerable())
	check(hub.player.health == hub.player.max_health, "Immer volle HP")


# --- Portal und Auswahl ---

func test_portal_opens_the_menu() -> void:
	SaveGame.win(1, sword)
	SaveGame.win(2, sword)
	await _open()
	check(not hub.menu.visible, "Anfangs zu")
	await walk(Hub.PORTAL)
	check(hub.menu.visible and paused, "Auswahl offen, Spiel steht")
	for tier in range(1, Dungeon.CONFIG.tiers.size() + 1):
		check(hub.menu.tier_button(tier).disabled == (tier > 3), "Tier %d gesperrt?" % tier)
	check(hub.menu.tier_button(3).has_focus(), "Höchstes freies ist vorgewählt")
	check(not hub.menu.get_node("%Running").visible, "Nichts fortzusetzen")
	hub.menu.get_node("%Back").pressed.emit()
	check(not hub.menu.visible and not paused, "Zurück schließt")
	for i in 30:
		await physics_frame
	check(not hub.menu.visible, "Bleibt zu, solange man darauf steht")
	await walk(Hub.START)
	await walk(Hub.PORTAL)
	check(hub.menu.visible, "Öffnet sich nach dem Weggehen wieder")
	hub.menu.close()


func test_starting_a_dungeon() -> void:
	SaveGame.win(1, sword)
	SaveGame.progress.weapon = daggers
	await _open()
	hub.menu.open()
	hub.menu.tier_button(2).pressed.emit()
	var dungeon := await _await_dungeon()
	check(dungeon != null and Dungeon.run.layout.tier == 2, "Dungeon in Tier 2")
	check(dungeon != null and dungeon.player.weapon == daggers, "Mit den gewählten Dolchen")


func test_resuming_a_dungeon() -> void:
	for tier in [1, 2, 3]:
		SaveGame.win(tier, sword)
	var saved := DungeonRun.new(DungeonGenerator.generate(Dungeon.CONFIG, 4711, 3))
	saved.weapon = spear
	saved.keys.append(0)
	SaveGame.store_run(saved)
	check(SaveGame.load_run() != null, "Geht auch ohne Neuladen")
	_reload()
	await _open()
	hub.menu.open()
	check(hub.menu.get_node("%Running").visible, "Fortsetzen wird angeboten")
	check(hub.menu.get_node("%Resume").has_focus(), "Fortsetzen ist vorgewählt")
	hub.menu.get_node("%Resume").pressed.emit()
	var dungeon := await _await_dungeon()
	check(dungeon != null and Dungeon.run.layout.level_seed == 4711 and Dungeon.run.keys == [0],
		"Derselbe Dungeon mit Schlüssel")
	check(dungeon != null and dungeon.player.weapon == spear, "Mit der Waffe von damals")


func _await_dungeon() -> Dungeon:
	var arrived := await until(func() -> bool:
		return current_scene is Dungeon and current_scene.is_node_ready() \
			and not LoadingScreen.is_loading(), 3000)
	return current_scene as Dungeon if arrived else null
