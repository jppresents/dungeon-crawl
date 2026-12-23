extends SceneTree
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_dungeon_tests.gd
## Mit -- test_name läuft nur dieser Test, so lassen sie sich parallel starten.
## Prüft den Generator über viele Seeds und spielt mehrere Level von Anfang bis Ende durch.

const SCENE := "res://levels/dungeon/dungeon.tscn"
const CONFIG := preload("res://levels/dungeon/dungeon_config.tres")
const Kind := RoomTemplate.Kind
const SEEDS := 1000
const PLAYED_SEEDS := 10

var _failures := 0
var _checks := 0
var dungeon: Dungeon
## Ereignisse, die in den Leveln zu hören gewesen wären.
var _heard: Dictionary[String, bool] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	physics_frame.connect(_drive)
	var only := OS.get_cmdline_user_args()
	for method in get_method_list():
		if method.name.begins_with("test_") and (only.is_empty() or method.name in only):
			print(method.name)
			await call(method.name)
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures else 0)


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


# --- Vorlagen ---

func test_templates() -> void:
	for template in CONFIG.templates:
		var what := template.resource_path.get_file()
		var inside := Rect2(-template.size / 2, template.size)
		for i in template.pillars.size():
			var pillar := template.pillars[i]
			var margin := template.pillar_radius + DungeonLayout.DOOR_WIDTH / 2
			check(absf(pillar.x) >= margin and absf(pillar.y) >= margin,
				"%s: Säule %s hält Mitte und Türwege frei" % [what, pillar])
			# Der dickste Gegner muss überall durchpassen.
			check(inside.grow(-template.pillar_radius - 26).has_point(pillar),
				"%s: Säule %s hat Platz zur Wand" % [what, pillar])
			for other in template.pillars.slice(i + 1):
				check(pillar.distance_to(other) >= template.pillar_radius * 2 + 26,
					"%s: Platz zwischen Säulen" % what)
		for spawn in template.spawns:
			check(inside.grow(-14).has_point(spawn), "%s: Gegner %s im Raum" % [what, spawn])
			for pillar in template.pillars:
				check(spawn.distance_to(pillar) >= template.pillar_radius + 14,
					"%s: Gegner %s nicht in Säule" % [what, spawn])


func test_portals_are_out_of_the_way() -> void:
	var lane := DungeonLayout.DOOR_WIDTH / 2 + Portal.REACH
	check(absf(Dungeon.PORTAL_OFFSET.x) > lane and absf(Dungeon.PORTAL_OFFSET.y) > lane,
		"Portale liegen neben den Laufwegen")
	for template in CONFIG.templates:
		if Kind.START in template.kinds or Kind.MINIBOSS in template.kinds:
			for pillar in template.pillars:
				check(pillar.distance_to(Dungeon.PORTAL_OFFSET) > template.pillar_radius + 24,
					"%s: Portal ist frei" % template.resource_path.get_file())


func test_weapon_spots_are_free() -> void:
	check(Dungeon.WEAPONS.size() == Dungeon.WEAPON_SPOTS.size(), "ein Platz je Waffe")
	var lane := DungeonLayout.DOOR_WIDTH / 2 + WeaponPickup.REACH
	for i in Dungeon.WEAPON_SPOTS.size():
		var spot := Dungeon.WEAPON_SPOTS[i]
		check(absf(spot.x) > lane and absf(spot.y) > lane, "%s liegt neben den Laufwegen" % spot)
		check(spot.distance_to(Dungeon.PORTAL_OFFSET) > Portal.LEAVE_DISTANCE + WeaponPickup.REACH,
			"%s liegt neben dem Portal" % spot)
		for other in Dungeon.WEAPON_SPOTS.slice(i + 1):
			check(spot.distance_to(other) > WeaponPickup.LEAVE_DISTANCE + WeaponPickup.REACH,
				"%s hat Abstand zu %s" % [spot, other])
		for template in CONFIG.templates:
			if Kind.START in template.kinds:
				check(Rect2(-template.size / 2, template.size).grow(-20).has_point(spot), "im Raum")
				for pillar in template.pillars:
					check(spot.distance_to(pillar) > template.pillar_radius + 14, "nicht in Säule")


# --- Generator ---

func test_same_seed_same_level() -> void:
	var seen := {}
	for level_seed in 100:
		var first := DungeonGenerator.generate(CONFIG, level_seed).fingerprint()
		check(first == DungeonGenerator.generate(CONFIG, level_seed).fingerprint(),
			"Seed %d ist reproduzierbar" % level_seed)
		seen[first] = true
	check(seen.size() > 95, "verschiedene Seeds ergeben verschiedene Level")


func test_many_seeds() -> void:
	var counts := {}
	for level_seed in SEEDS:
		var layout := DungeonGenerator.generate(CONFIG, level_seed)
		_check_layout(layout, CONFIG, level_seed)
		counts[layout.rooms.size()] = true
	check(counts.size() == 3, "6, 7 und 8 Räume kommen vor")


func test_other_lengths() -> void:
	for count: int in [6, 10, 15, 25, 40]:
		var config: DungeonConfig = CONFIG.duplicate()
		config.min_rooms = count
		config.max_rooms = count
		for level_seed in 60:
			_check_layout(DungeonGenerator.generate(config, level_seed), config, level_seed)


func _check_layout(layout: DungeonLayout, config: DungeonConfig, level_seed: int) -> void:
	var where := "Seed %d: " % level_seed
	check(layout != null, where + "Level entsteht")
	if layout == null:
		return
	var rooms := layout.rooms
	check(rooms.size() >= config.min_rooms and rooms.size() <= config.max_rooms, where + "Raumzahl")
	for kind: Kind in [Kind.START, Kind.MINIBOSS, Kind.BOSS]:
		check(rooms.filter(func(room: RoomPlan) -> bool: return room.kind == kind).size() == 1,
			where + "genau ein Raum der Art %d" % kind)
	check(rooms.any(func(room: RoomPlan) -> bool: return room.kind == Kind.COMBAT), where + "Kampfraum")
	check(rooms.any(func(room: RoomPlan) -> bool: return room.lock != RoomPlan.NONE), where + "Schloss")

	check(_reachable(layout, RoomPlan.NONE).size() == rooms.size(), where + "alles erreichbar")
	var boss := layout.first_of(Kind.BOSS)
	for room in rooms:
		if room.key != RoomPlan.NONE:
			check(boss.id not in _reachable(layout, room.key), where + "Schlüssel wird gebraucht")
	check(layout.neighbours(boss).size() == 1, where + "Boss liegt am Ende")

	# Der Miniboss liegt auf halbem Hauptweg und auf jedem Weg zum Boss.
	var path: Array[int] = []
	var step := boss
	while step.parent != RoomPlan.NONE:
		path.push_front(step.id)
		step = rooms[step.parent]
	var ratio := (path.find(layout.first_of(Kind.MINIBOSS).id) + 1.0) / path.size()
	check(ratio >= 0.4 and ratio <= 0.65, where + "Miniboss in der Mitte, ist %.2f" % ratio)

	var areas: Array[Rect2] = []
	for room in rooms:
		areas.append(room.rect().grow(DungeonLayout.WALL))
		check(room.waves.all(func(wave: Array) -> bool:
			return wave.size() <= room.template.spawns.size()), where + "genug Gegnerpunkte")
	for i in areas.size():
		for j in range(i + 1, areas.size()):
			check(not areas[i].intersects(areas[j]), where + "Räume %d und %d getrennt" % [i, j])
	for room in rooms.slice(1):
		check(room.cell.distance_squared_to(rooms[room.parent].cell) == 1, where + "Nachbarfeld")
		# Bis zur Außenkante der Gangwände, sonst ragen sie in fremde Räume.
		var corridor := layout.corridor(room).grow(DungeonLayout.WALL - 0.1)
		for other in rooms:
			if other != room and other.id != room.parent:
				check(not corridor.intersects(areas[other.id]), where + "Gang meidet andere Räume")


## Spielt den Ablauf durch: Ein Schloss geht erst auf, wenn sein Schlüssel erreicht ist.
func _reachable(layout: DungeonLayout, missing_key: int) -> Array[int]:
	var reached: Array[int] = [0]
	var keys: Array[int] = []
	var grew := true
	while grew:
		grew = false
		for room in layout.rooms:
			if room.id in reached:
				if room.key != RoomPlan.NONE and room.key != missing_key and room.key not in keys:
					keys.append(room.key)
					grew = true
			elif room.parent in reached and (room.lock == RoomPlan.NONE or room.lock in keys):
				reached.append(room.id)
				grew = true
	return reached


func test_sized_sprites_exist() -> void:
	for template in Dungeon.CONFIG.templates:
		check(ResourceLoader.exists("res://assets/pillar_%d.png" % int(template.pillar_radius)),
			"Säulengrafik für %s" % template.resource_path)
	for radius: float in DungeonRoomView.SEALS.values():
		check(radius == 0.0 or ResourceLoader.exists("res://assets/seal_%d.png" % int(radius)),
			"Siegelgrafik mit Radius %d" % int(radius))


# --- Spiel ---

func test_unknown_rooms_are_hidden() -> void:
	for level_seed in range(1, 11):
		await open_level(level_seed)
		for room in dungeon.rooms:
			var plan := room.plan
			var expected := plan.id == 0 or (plan.parent == 0 and plan.lock == RoomPlan.NONE)
			check(room.visible == expected, "Seed %d: Raum %d sichtbar" % [level_seed, plan.id])
			for foe in room._enemies:
				check(foe.visible == expected, "Gegner in unbekannten Räumen sind verborgen")


func open_level(level_seed: int) -> void:
	Dungeon.start_new(level_seed)
	change_scene_to_file(SCENE)
	await _wait_for_scene(dungeon)
	dungeon.player.max_health = 99
	dungeon.player.health = 99
	dungeon.add_child(DungeonSounds.new(dungeon, func(event: String) -> void: _heard[event] = true))


func _wait_for_scene(old: Variant) -> void:
	var old_id: int = old.get_instance_id() if is_instance_valid(old) else 0
	while current_scene == null or current_scene.get_instance_id() == old_id \
			or not current_scene.is_node_ready() or LoadingScreen.is_loading():
		await process_frame
	dungeon = current_scene
	# Der Test steuert selbst, deshalb liefert der Joystick nichts mehr.
	dungeon.set_physics_process(false)


## Ersetzt den Physikschritt des Dungeons ohne dessen Eingaben.
func _drive() -> void:
	if is_instance_valid(dungeon) and dungeon.is_inside_tree() and dungeon.is_node_ready():
		dungeon._update_room()
		dungeon._try_locks()


## Läuft geradeaus wie ein Mensch, mit echter Kollision.
func walk(goal: Vector2, limit := 700) -> bool:
	var player := dungeon.player
	for i in limit:
		var offset := goal - player.global_position
		if offset.length() < 5.0:
			player.move_input = Vector2.ZERO
			return true
		player.move_input = (offset / 10.0).limit_length()
		await physics_frame
	player.move_input = Vector2.ZERO
	return false


func path_to(from: RoomPlan, to: RoomPlan) -> Array[RoomPlan]:
	var rooms := Dungeon.run.layout.rooms
	var up: Array[RoomPlan] = [from]
	while up.back().parent != RoomPlan.NONE:
		up.append(rooms[up.back().parent])
	var down: Array[RoomPlan] = [to]
	while down.back() not in up:
		down.append(rooms[down.back().parent])
	down.reverse()
	# down[0] ist der gemeinsame Vorfahre.
	return up.slice(1, up.find(down[0]) + 1) + down.slice(1)


func go_to(target: RoomPlan) -> bool:
	for room in path_to(dungeon.current.plan, target):
		if not await walk(room.center):
			return false
		if not await fight():
			return false
	return dungeon.current.plan == target


## Besiegt alles im aktuellen Raum und prüft dabei die Gitter.
func fight() -> bool:
	var room := dungeon.current
	for i in 900:
		if room.is_cleared:
			break
		if room.is_fighting:
			check(room._gates.all(func(gate: Door) -> bool: return gate.is_closed()), "Gitter zu")
		for enemy in room._enemies:
			if is_instance_valid(enemy) and not enemy.is_dead():
				# Manche sind zeitweise geschützt, hier geht es nur um den Ablauf.
				enemy.shatter()
		await physics_frame
	check(room._gates.all(func(gate: Door) -> bool: return not gate.is_closed()), "Gitter offen")
	# Belohnungen erscheinen in der Mitte und müssen erst eingesammelt werden.
	for i in 5:
		await physics_frame
	return room.is_cleared


func test_play_through() -> void:
	for level_seed in range(1, PLAYED_SEEDS + 1):
		await open_level(level_seed)
		var layout := Dungeon.run.layout
		var where := "Seed %d: " % level_seed
		var locked := layout.rooms.filter(
			func(room: RoomPlan) -> bool: return room.lock != RoomPlan.NONE)
		for room: RoomPlan in locked:
			var parent := layout.rooms[room.parent]
			var key_room := layout.rooms.filter(
				func(other: RoomPlan) -> bool: return other.key == room.lock)[0] as RoomPlan
			check(await go_to(parent), where + "Raum vor dem Schloss erreichbar")
			if room.lock not in Dungeon.run.keys:
				check(not await walk(room.center, 300), where + "Schloss hält ohne Schlüssel")
				check(await walk(parent.center), where + "zurück in die Mitte")
			check(await go_to(key_room), where + "Schlüsselraum erreichbar")
			check(room.lock in Dungeon.run.keys, where + "Schlüssel eingesammelt")
		for room in layout.rooms:
			if room.kind != Kind.BOSS:
				check(await go_to(room), where + "Raum %d erreichbar" % room.id)
		check(await go_to(layout.first_of(Kind.BOSS)), where + "Boss erreichbar")
		check(dungeon.rooms.all(func(room: DungeonRoom) -> bool: return room.visible), where + "alles sichtbar")
		check(Dungeon.run.visited.size() == layout.rooms.size(), where + "alles besucht")
	for event: String in ["gate_close", "gate_open", "unlock", "key", "wave", "cleared", "portal"]:
		check(event in _heard, "Ereignis zu hören: " + event)
	# Erst vom Ausgang herunter, dann hinein: Der nächste Level beginnt.
	var old := dungeon
	var old_run := Dungeon.run
	var exit := dungeon.player.global_position
	await walk(exit + Vector2(0, 40))
	dungeon.player.move_input = Vector2.UP
	check(await until(func() -> bool: return Dungeon.run != old_run, 300), "Ausgang führt weiter")
	await _wait_for_scene(old)
	check(dungeon.current.plan.kind == Kind.START, "neuer Level beginnt am Start")
	check(dungeon.player.is_warping(), "Spieler erscheint aus dem Portal")
	check(await until(func() -> bool: return not dungeon.player.is_warping(), 60), "und ist dann da")


func weapons_on_floor() -> Array[WeaponPickup]:
	var result: Array[WeaponPickup] = []
	result.assign(dungeon.rooms[0].get_children().filter(
		func(node: Node) -> bool: return node is WeaponPickup))
	return result


## Ob das Spiel selbst den Klang abgespielt hat.
func is_playing(sound: String) -> bool:
	for node in dungeon.get_children():
		if node is CombatSounds:
			return (node as CombatSounds).pool._voices.any(func(voice: AudioStreamPlayer) -> bool:
				return voice.stream and voice.stream.resource_path.get_file().begins_with(sound))
	return false


func test_weapon_swap() -> void:
	await open_level(1)
	var player := dungeon.player
	var center := player.global_position
	var sword := player.weapon
	check(sword.title == "Schwert", "beginnt mit dem Schwert")
	check(weapons_on_floor().size() == Dungeon.WEAPONS.size() - 1, "alle anderen liegen da")
	var pickup := weapons_on_floor()[0]
	var found := pickup.weapon
	check(await walk(pickup.global_position), "Waffe erreichbar")
	check(player.weapon == found and pickup.weapon == sword, "getauscht, die alte liegt da")
	check(player.attack_data == found.attack, "Angriff der neuen Waffe")
	check(is_playing("dungeon_swap"), "Tausch zu hören")
	await until(func() -> bool: return false, 60)
	check(player.weapon == found, "Stehenbleiben tauscht nicht zurück")
	check(await walk(center) and await walk(pickup.global_position), "weg und wieder hin")
	check(player.weapon == sword and pickup.weapon == found, "zurückgetauscht")
	await walk(center)
	await walk(pickup.global_position)

	var hit := AttackData.new()
	hit.damage = 999
	var old := dungeon
	player.receive_hit(hit, Vector2.ZERO)
	await _wait_for_scene(old)
	check(dungeon.player.weapon == found, "Waffe bleibt nach dem Tod")
	check(weapons_on_floor().all(func(other: WeaponPickup) -> bool: return other.weapon != found),
		"die getragene liegt nicht noch einmal da")
	old = dungeon
	dungeon._next_level()
	await _wait_for_scene(old)
	check(dungeon.player.weapon == found, "Waffe bleibt im nächsten Dungeon")


func test_arrow_wakes_waiting_enemy() -> void:
	await open_level(1)
	var room := dungeon.rooms[Dungeon.run.layout.first_of(Kind.TRAVEL).id]
	var foe := room._enemies[0]
	check(not foe.is_physics_processing(), "wartet")
	foe.receive_hit(AttackData.new(), foe.global_position + Vector2.LEFT)
	check(foe.is_physics_processing(), "wehrt sich nach einem Treffer")


func test_hit_feedback() -> void:
	await open_level(1)
	dungeon.player.receive_hit(AttackData.new(), Vector2.ZERO)
	check(Engine.time_scale < 1.0, "Trefferpause beginnt")
	check(dungeon.camera._shake == HitFeedback.HURT_SHAKE, "Kamera wackelt")
	check(await until(func() -> bool: return Engine.time_scale == 1.0, 60), "Zeit läuft weiter")
	dungeon.player.landed_hit.emit(dungeon.player)
	check(Engine.time_scale < 1.0, "auch bei eigenen Treffern")
	await until(func() -> bool: return Engine.time_scale == 1.0, 60)


func test_large_map() -> void:
	await open_level(1)
	var map: DungeonMap = dungeon.get_node("Interface/Map")
	var controls: TouchControls = dungeon.get_node("Interface/TouchControls")
	var attacks := [0]
	controls.attack_pressed.connect(func() -> void: attacks[0] += 1)
	var is_small := func() -> bool: return map._openness == 0.0 and not paused

	press_key(KEY_M)
	check(map.is_open and paused, "M öffnet die Karte und hält das Spiel an")
	check(await until(func() -> bool: return map._openness == 1.0, 120), "Karte wird groß")
	press_key(KEY_SPACE)
	check(not map.is_open, "nächste Taste schließt die Karte")
	check(await until(is_small, 120), "Karte ist klein, das Spiel läuft weiter")
	check(attacks[0] == 0, "Schließen greift nicht an")

	touch(map.small_area().get_center())
	check(map.is_open, "Antippen öffnet die Karte")
	touch(Vector2(300, 200))
	check(not map.is_open and attacks[0] == 0, "nächste Berührung schließt nur die Karte")
	check(await until(is_small, 120), "Karte ist wieder klein")
	touch(controls.attack_center())
	check(not map.is_open and attacks[0] == 1, "neben der Karte wird angegriffen")

	press_key(KEY_M)
	paused = false
	check(await until(func() -> bool: return not map.is_open and is_small.call(), 120),
		"Fortsetzen von außen schließt die Karte")


func test_map_marks_known_things() -> void:
	await open_level(1)
	var map: DungeonMap = dungeon.get_node("Interface/Map")
	var run := Dungeon.run
	var boss := run.layout.first_of(Kind.BOSS)
	var key_room := run.layout.rooms.filter(
		func(room: RoomPlan) -> bool: return room.key != RoomPlan.NONE)[0] as RoomPlan
	check(not map.is_boss_marked(boss) and not map.is_key_marked(key_room), "Unbekanntes fehlt")
	run.visited.append_array([boss.id, key_room.id])
	check(map.is_boss_marked(boss) and map.is_key_marked(key_room), "Besuchtes ist eingezeichnet")
	run.keys.append(key_room.key)
	check(not map.is_key_marked(key_room), "eingesammelter Schlüssel verschwindet")


func press_key(key: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.physical_keycode = key
		event.pressed = pressed
		root.push_input(event)


func touch(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = at
		event.pressed = pressed
		root.push_input(event, true)


func test_death_keeps_progress() -> void:
	await open_level(3)
	var layout := Dungeon.run.layout
	var run := Dungeon.run
	for room in layout.rooms:
		if room.key != RoomPlan.NONE:
			await go_to(room)
	await go_to(layout.first_of(Kind.MINIBOSS))
	check(run.miniboss_beaten, "Miniboss besiegt")
	var opened := run.opened_locks.duplicate()
	var hit := AttackData.new()
	hit.damage = 999
	var old := dungeon
	dungeon.player._hurt_left = 0.0
	dungeon.player.receive_hit(hit, Vector2.ZERO)
	await _wait_for_scene(old)
	check(Dungeon.run == run, "gleicher Level nach dem Tod")
	check(dungeon.player.health == 5, "volle Leben")
	check(run.keys.size() == 1 and run.opened_locks == opened, "Schlüssel und Schlösser bleiben")
	check(dungeon.current.plan.kind == Kind.START, "beginnt am Start")
	for room in dungeon.rooms:
		if room.plan.kind == Kind.COMBAT:
			check(not room.is_cleared, "Kampfräume sind zurückgesetzt")
	check(await walk(dungeon.player.global_position + Dungeon.PORTAL_OFFSET) \
		or dungeon.current.plan.kind == Kind.MINIBOSS, "Portal erreichbar")
	check(await until(func() -> bool: return dungeon.current.plan.kind == Kind.MINIBOSS, 60),
		"Portal führt zum Miniboss")
	check(not dungeon.current.is_fighting, "Miniboss bleibt besiegt")
	await until(func() -> bool: return false, 60)
	check(dungeon.current.plan.kind == Kind.MINIBOSS, "Portal schickt nicht sofort zurück")


func test_portal_needs_leaving_after_arrival() -> void:
	Dungeon.start_new(3)
	Dungeon.run.miniboss_beaten = true
	change_scene_to_file(SCENE)
	await _wait_for_scene(dungeon)
	var player := dungeon.player
	var is_at := func(kind: Kind) -> bool: return dungeon.current.plan.kind == kind
	var here := player.global_position + Dungeon.PORTAL_OFFSET
	var there := Dungeon.run.layout.first_of(Kind.MINIBOSS).center + Dungeon.PORTAL_OFFSET
	var stand := func(at: Vector2) -> void:
		player.global_position = at
		await until(func() -> bool: return false, 5)
		await until(func() -> bool: return not player.is_warping(), 120)

	await stand.call(here + Vector2(Portal.LEAVE_DISTANCE - 4, 0))
	await stand.call(here)
	check(is_at.call(Kind.MINIBOSS), "Portal löst beim ersten Betreten aus")
	await stand.call(there + Vector2(Portal.LEAVE_DISTANCE - 4, 0))
	await stand.call(there)
	check(is_at.call(Kind.MINIBOSS), "Schritt an den Rand reicht nicht für die Rückreise")
	await stand.call(there + Vector2(Portal.LEAVE_DISTANCE + 4, 0))
	await stand.call(there)
	check(is_at.call(Kind.START), "Nach dem Verlassen löst das Portal wieder aus")


func test_warp_blocks_player() -> void:
	await open_level(1)
	var player := dungeon.player
	var center := player.global_position + Vector2(10, 0)
	player.vanish(center, Color.WHITE)
	player.move_input = Vector2.LEFT
	player.press_attack()
	check(not player.receive_hit(AttackData.new(), Vector2.ZERO), "unverwundbar")
	check(await until(func() -> bool: return player.warp_amount() == 1.0, 60), "verschwindet ganz")
	await process_frame
	await process_frame
	check(dungeon._screen.modulate == Color.BLACK, "Bild ist schwarz")
	check(player.global_position.is_equal_approx(center), "wird ins Portal gezogen")
	check(not player.attack.is_running(), "greift dabei nicht an")
	player.appear()
	check(await until(func() -> bool: return not player.is_warping(), 60), "erscheint wieder")
	check(player.warp_amount() == 0.0, "ist ganz da")
	await until(func() -> bool: return false, 5)
	check(dungeon._screen.modulate == Color.WHITE, "Bild ist wieder hell")
	check(player.global_position.x < center.x, "lässt sich wieder steuern")
	player.move_input = Vector2.ZERO


func test_enemies_stay_in_their_room() -> void:
	for level_seed in range(1, 6):
		await open_level(level_seed)
		var travel := Dungeon.run.layout.first_of(Kind.TRAVEL)
		var room := dungeon.rooms[travel.id]
		var start: Array = room._enemies.map(func(foe: Enemy) -> Vector2: return foe.position)
		await until(func() -> bool: return false, 60)
		check(start == room._enemies.map(func(foe: Enemy) -> Vector2: return foe.position),
			"Gegner warten, bis jemand kommt")
		var door := DungeonLayout.doorway(travel, Dungeon.run.layout.neighbours(travel)[0])
		var player := dungeon.player
		player.global_position = travel.center
		await until(func() -> bool: return dungeon.current == room)
		check(not room.is_fighting, "Durchgangsraum bleibt offen")
		# In der Tür stehen zieht alle Gegner an, durch dürfen sie nicht.
		player.global_position = door
		for i in 300:
			player.global_position = door
			await physics_frame
		for foe in room._enemies:
			check(travel.rect().grow(1).has_point(foe.global_position), "Gegner bleibt im Raum")
