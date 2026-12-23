extends SceneTree
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_dungeon_tests.gd
## Mit -- test_name läuft nur dieser Test, so lassen sie sich parallel starten.
## Prüft den Generator über viele Seeds und spielt mehrere Level von Anfang bis Ende durch.

const SCENE := "res://levels/dungeon/dungeon.tscn"
const CONFIG := preload("res://levels/dungeon/dungeon_config.tres")
const Kind := RoomTemplate.Kind
const SEEDS := 1000
## Mit Schloss und Miniboss, für alles, was nicht vom Tier abhängt.
const TIER := 3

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
			# Siege früherer Tests sollen nicht nachwirken. Gespeichert wird hier nichts.
			SaveGame.use_file("")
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

## Der dickste Boss. Wo er durchkommt, kommt jeder durch.
const WIDEST := Boss.FINAL_RADIUS
const FLIPS: Array[Vector2] = [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]


func test_templates() -> void:
	for template in CONFIG.templates:
		var what := template.resource_path.get_file()
		var nav := template.build_nav(Vector2.ZERO)
		# Hier liegen Belohnungen, und hier landet, wer den Raum betritt.
		check(nav.is_free(Vector2.ZERO, 24), "%s: Mitte ist frei" % what)
		for dir: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var door := dir * template.size / 2.0
			for depth: float in [WIDEST + 1.0, 28.0, 42.0]:
				for side: float in [-10.0, 0.0, 10.0]:
					check(nav.is_free(door - dir * depth + dir.orthogonal() * side, WIDEST),
						"%s: Platz vor der Tür %s" % [what, dir])
			check(not nav.path(Vector2.ZERO, door - dir * (WIDEST + 1.0), WIDEST).is_empty(),
				"%s: Weg zur Tür %s" % [what, dir])
		for spawn in template.spawns:
			check(nav.is_free(spawn, 14), "%s: Gegner %s steht frei" % [what, spawn])
			check(not nav.path(spawn, Vector2.ZERO, WIDEST).is_empty(),
				"%s: Gegner %s findet zur Mitte" % [what, spawn])
		_check_no_hideouts(template, nav)


## Wo der Spieler hinkommt, muss auch der dickste Gegner nah genug herankommen.
func _check_no_hideouts(template: RoomTemplate, nav: RoomNav) -> void:
	var half := template.size / 2.0
	var hideouts := 0
	for x in range(int(-half.x), int(half.x), 16):
		for y in range(int(-half.y), int(half.y), 16):
			var spot := Vector2(x, y)
			if not nav.is_free(spot, 7):
				continue
			var way := nav.path(Vector2.ZERO, spot, WIDEST)
			if way.is_empty() or way[-1].distance_to(spot) > 24:
				hideouts += 1
	check(hideouts == 0, "%s: %d Verstecke" % [template.resource_path.get_file(), hideouts])


func test_mirrored_templates() -> void:
	var template: RoomTemplate = load("res://levels/dungeon/templates/combat_winding.tres")
	for flip in FLIPS:
		var turned := template.mirrored(flip)
		var nav := template.build_nav(Vector2.ZERO)
		var turned_nav := turned.build_nav(Vector2.ZERO)
		for i in 200:
			var spot := Vector2(i % 20 - 10, i / 20 - 5) * 27.0
			check(nav.is_free(spot, 7) == turned_nav.is_free(spot * flip, 7),
				"%s gespiegelt mit %s" % [spot, flip])
	check(template.walls[0].position == Vector2(-120, -176), "Vorlage bleibt unverändert")


func test_walls_grow_out_of_the_room_grid() -> void:
	for template in CONFIG.templates:
		for box: Rect2 in template.walls + template.low_walls:
			check(box.position.snapped(Vector2(8, 8)) == box.position and box.size.x >= 16 and box.size.y >= 16,
				"%s: %s passt zu den Grafiken" % [template.resource_path.get_file(), box])


# --- Wegfindung ---

func test_nav_goes_around() -> void:
	var nav := RoomNav.new(Rect2(0, 0, 320, 240))
	nav.add_box(Rect2(150, 0, 16, 180))
	nav.add_circle(Vector2(60, 120), 15)
	var from := Vector2(100, 40)
	var to := Vector2(220, 40)
	check(nav.is_straight_free(from, Vector2(100, 200), 7), "freie Bahn")
	check(not nav.is_straight_free(from, to, 7), "Wand im Weg")
	check(not nav.is_straight_free(Vector2(20, 120), Vector2(100, 120), 7), "Säule im Weg")
	var at := from
	for i in 200:
		if nav.is_straight_free(at, to, 7):
			break
		at = at.move_toward(nav.next_corner(at, to, 7), 4.0)
		check(nav.is_free(at, 5.5), "%s liegt nicht in der Wand" % at)
	check(nav.is_straight_free(at, to, 7), "kommt um die Wand herum")
	check(nav.free_spot(Vector2(152, 60), 7).distance_to(Vector2(152, 60)) < 24, "nächste freie Stelle")
	check(nav.is_free(nav.free_spot(Vector2(158, 60), 13), 13), "auch für Dicke")
	nav.add_box(Rect2(150, 180, 16, 60))
	check(nav.path(from, to, 7).is_empty(), "kein Weg durch geschlossene Wände")
	check(nav.next_corner(from, to, 7) == from, "bleibt dann stehen")


func test_portals_are_out_of_the_way() -> void:
	var lane := DungeonLayout.DOOR_WIDTH / 2 + Portal.REACH
	for spot: Vector2 in [Dungeon.PORTAL_OFFSET, Dungeon.HUB_PORTAL_OFFSET]:
		check(absf(spot.x) > lane and absf(spot.y) > lane, "Portale liegen neben den Laufwegen")
		for template in CONFIG.templates:
			if Kind.START in template.kinds or Kind.MINIBOSS in template.kinds:
				for flip in FLIPS:
					check(template.mirrored(flip).build_nav(Vector2.ZERO).is_free(spot, 24),
						"%s: Portal ist frei" % template.resource_path.get_file())
	check(Dungeon.PORTAL_OFFSET.distance_to(Dungeon.HUB_PORTAL_OFFSET) > 2 * Portal.TITLE_DISTANCE,
		"Portale im Startraum sind nicht zu verwechseln")


# --- Generator ---

func test_same_seed_same_level() -> void:
	var seen := {}
	for level_seed in 100:
		var first := DungeonGenerator.generate(CONFIG, level_seed, TIER).fingerprint()
		check(first == DungeonGenerator.generate(CONFIG, level_seed, TIER).fingerprint(),
			"Seed %d ist reproduzierbar" % level_seed)
		seen[first] = true
	check(seen.size() > 95, "verschiedene Seeds ergeben verschiedene Level")


func test_many_seeds() -> void:
	for tier in range(1, CONFIG.tiers.size() + 1):
		for level_seed in SEEDS:
			_check_layout(DungeonGenerator.generate(CONFIG, level_seed, tier), CONFIG, level_seed)


func test_other_lengths() -> void:
	for count: int in [6, 10, 15, 25, 40]:
		var tier: DungeonTier = CONFIG.tiers[TIER - 1].duplicate()
		tier.rooms = count
		tier.branches = maxi(1, count * 3 / 10)
		tier.locks = maxi(1, count / 7)
		var config: DungeonConfig = CONFIG.duplicate()
		config.tiers = CONFIG.tiers.duplicate()
		config.tiers[TIER - 1] = tier
		for level_seed in 60:
			_check_layout(DungeonGenerator.generate(config, level_seed, TIER), config, level_seed)


# --- Tiers ---

func test_tiers_use_everything() -> void:
	var enemies := CONFIG.enemies_until(CONFIG.tiers.size())
	for enemy in EnemyRoster.SCENES:
		check(enemies.count(enemy) == 1, "%s kommt in genau einem Tier dazu" % enemy)
		check(CONFIG.enemy_counts.has(enemy), "%s liegt im Beutel" % enemy)
	check(enemies.size() == EnemyRoster.SCENES.size(), "keine unbekannten Gegner")
	var last: DungeonTier = CONFIG.tiers.back()
	check(last.locks == Door.KEY_COLORS.size(), "am Ende kommen alle Schlüsselfarben vor")
	check(last.upgrades_after_miniboss == 2 * Enemy.MAX_TIER, "am Ende gibt es die höchsten Stufen")
	check(last.boss_skills == 4, "am Ende hat der Boss vier Fähigkeiten")


## Jedes Tier bringt etwas Neues und nimmt nichts zurück.
func test_every_tier_is_harder() -> void:
	for i in range(1, CONFIG.tiers.size()):
		var before := CONFIG.tiers[i - 1]
		var tier := CONFIG.tiers[i]
		var grew := not tier.new_enemies.is_empty()
		for value: StringName in [&"rooms", &"branches", &"locks", &"has_travel_rooms", &"has_miniboss",
				&"waves_before_miniboss", &"waves_after_miniboss", &"upgrades_before_miniboss",
				&"upgrades_after_miniboss", &"max_wave_size", &"boss_skills"]:
			check(int(tier.get(value)) >= int(before.get(value)), "Tier %d: %s sinkt nicht" % [i + 1, value])
			grew = grew or int(tier.get(value)) > int(before.get(value))
		check(grew, "Tier %d ist schwerer als das davor" % (i + 1))


func test_first_tier_is_simple() -> void:
	for level_seed in 100:
		var rooms := DungeonGenerator.generate(CONFIG, level_seed, 1).rooms
		check(rooms.size() == 5, "fünf Räume")
		for room in rooms:
			check(room.parent == room.id - 1, "linear")
			check(room.lock == RoomPlan.NONE and room.key == RoomPlan.NONE, "keine Schlösser")
			var expected := Kind.COMBAT
			if room.id == 0:
				expected = Kind.START
			elif room.id == 4:
				expected = Kind.BOSS
			check(room.kind == expected, "nur Kampfräume zwischen Start und Boss")


func test_upgrades_are_rolled() -> void:
	for number in range(1, CONFIG.tiers.size() + 1):
		var tier := CONFIG.tiers[number - 1]
		var splits := {}
		for level_seed in 200:
			var early := {}
			var late := {}
			for room in DungeonGenerator.generate(CONFIG, level_seed, number).rooms:
				(late if room.is_late else early)[Vector2i(room.health_tier, room.damage_tier)] = true
			var where := "Tier %d, Seed %d: " % [number, level_seed]
			check(early.size() == 1 and late.size() <= 1, where + "gleiche Stufen in jedem Abschnitt")
			var first: Vector2i = early.keys()[0]
			var last: Vector2i = late.keys()[0] if late else first
			check(first.x + first.y == tier.upgrades_before_miniboss, where + "Stufen davor")
			check(last.x + last.y == tier.upgrades_after_miniboss, where + "Stufen danach")
			check(first.x <= last.x and first.y <= last.y, where + "danach nie leichter")
			for split: Vector2i in [first, last]:
				check(mini(split.x, split.y) >= 0 and maxi(split.x, split.y) <= Enemy.MAX_TIER
					and absi(split.x - split.y) <= CONFIG.max_upgrade_gap, where + "erlaubte Stufen %s" % split)
			splits[last] = true
		var is_open := tier.upgrades_after_miniboss not in [0, 2 * Enemy.MAX_TIER]
		check(splits.size() > 1 if is_open else splits.size() == 1, "Tier %d: Aufteilung schwankt" % number)


func test_upgrades_reach_the_enemies() -> void:
	await open_level(1, CONFIG.tiers.size())
	var layout := Dungeon.run.layout
	for kind: Kind in [Kind.TRAVEL, Kind.BOSS]:
		var plan := layout.first_of(kind)
		if kind == Kind.BOSS:
			dungeon.player.global_position = plan.center
			await until(func() -> bool: return dungeon.current.plan == plan)
		var foes := dungeon.rooms[plan.id]._enemies
		check(not foes.is_empty(), "Gegner sind da")
		for foe in foes:
			check(foe.health_tier == 3 and foe.damage_tier == 3, "%s hat beide Stufen" % foe.name)


func test_menu_opens_the_hub() -> void:
	change_scene_to_file("res://ui/main_menu.tscn")
	var is_menu := func() -> bool:
		return current_scene != null and current_scene.scene_file_path.ends_with("main_menu.tscn")
	check(await until(is_menu), "Menü öffnet sich")
	dungeon = null
	current_scene.get_node("%Dungeon").pressed.emit()
	var hub := await wait_for_hub()
	check(hub.player.global_position == Hub.START, "beginnt im Hof")
	check(not hub.player.is_warping(), "ohne Ankunft durch das Portal")


func test_address_opens_a_level() -> void:
	var menu: GDScript = load("res://ui/main_menu.gd")
	Dungeon.run = null
	for query: String in ["", "?unlock=1", "?seed=", "?seed=abc", "?tier=2"]:
		check(not menu.start_from_address(query) and Dungeon.run == null, "'%s' führt in den Hub" % query)
	SaveGame.win(1, WeaponRoster.first())
	for case: Array in [["?seed=123", 1], ["?seed=123&tier=2", 2], ["?tier=2&seed=123", 2],
			["?seed=123&tier=9", 2], ["?seed=123&tier=0", 1]]:
		check(menu.start_from_address(case[0]), "%s öffnet einen Level" % case[0])
		check(Dungeon.run.layout.level_seed == 123 and Dungeon.run.layout.tier == case[1],
			"%s: Level 123 in Tier %d" % case)


func _check_layout(layout: DungeonLayout, config: DungeonConfig, level_seed: int) -> void:
	var where := "Seed %d: " % level_seed
	if layout:
		where = "Tier %d, " % layout.tier + where
	check(layout != null, where + "Level entsteht")
	if layout == null:
		return
	var rooms := layout.rooms
	var tier := config.tiers[layout.tier - 1]
	check(rooms.size() == tier.rooms, where + "Raumzahl")
	for kind: Kind in [Kind.START, Kind.MINIBOSS, Kind.BOSS]:
		var expected := int(tier.has_miniboss) if kind == Kind.MINIBOSS else 1
		check(rooms.filter(func(room: RoomPlan) -> bool: return room.kind == kind).size() == expected,
			where + "%d Räume der Art %d" % [expected, kind])
	check(rooms.any(func(room: RoomPlan) -> bool: return room.kind == Kind.COMBAT), where + "Kampfraum")
	check(rooms.filter(func(room: RoomPlan) -> bool: return room.lock != RoomPlan.NONE).size() == tier.locks,
		where + "Zahl der Schlösser")
	check(rooms.filter(func(room: RoomPlan) -> bool: return room.key != RoomPlan.NONE).size() == tier.locks,
		where + "Zahl der Schlüssel")
	_check_enemies(layout, config, where)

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
	if tier.has_miniboss:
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


func _check_enemies(layout: DungeonLayout, config: DungeonConfig, where: String) -> void:
	var tier := config.tiers[layout.tier - 1]
	var allowed := config.enemies_until(layout.tier)
	var seen := {}
	for room in layout.rooms:
		for wave in room.waves:
			for name: StringName in wave:
				seen[name] = true
				if not BossRoster.has(name):
					check(name in allowed, where + "%s ist noch nicht dran" % name)
	# Künstlich verkürzte Dungeons haben nicht für alle Platz.
	if config == CONFIG:
		for name in tier.new_enemies:
			check(seen.has(name), where + "%s ist neu und kommt vor" % name)
	var boss: StringName = layout.first_of(Kind.BOSS).waves[0][0]
	var skills := BossRoster._skills(boss).size()
	check(skills == tier.boss_skills, where + "%s hat %d Fähigkeiten" % [boss, skills])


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


func open_level(level_seed: int, tier := TIER) -> void:
	Dungeon.start_new(level_seed, tier)
	change_scene_to_file(SCENE)
	await _wait_for_scene(dungeon)
	dungeon.player.max_health = 990
	dungeon.player.health = 990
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


## Läuft wie ein Mensch, mit echter Kollision: im Raum um Hindernisse herum, zwischen
## den Räumen geradeaus durch die Tür.
func walk(goal: Vector2, limit := 900) -> bool:
	var player := dungeon.player
	for i in limit:
		var offset := goal - player.global_position
		var nav := dungeon.current.nav
		if nav.area.has_point(player.global_position):
			# Der Raum endet an der Tür, bis dahin führt die Wegfindung.
			var target := goal
			if not nav.area.has_point(goal):
				target = nav.area.get_center() + nav.area.size / 2.0 * _toward(nav.area, goal)
				if player.global_position.distance_to(target) < 12.0:
					target = goal
			if target != goal or nav.area.has_point(goal):
				if not nav.is_straight_free(player.global_position, target, player.radius):
					target = nav.next_corner(player.global_position, target, player.radius)
				offset = target - player.global_position if target != goal else offset
		if offset.length() < 5.0:
			player.move_input = Vector2.ZERO
			return true
		player.move_input = (offset / 10.0).limit_length()
		await physics_frame
	player.move_input = Vector2.ZERO
	return false


## Himmelsrichtung, in der [param goal] außerhalb von [param area] liegt.
func _toward(area: Rect2, goal: Vector2) -> Vector2:
	var offset := (goal - area.get_center()) / area.size
	return Vector2(signf(offset.x), 0) if absf(offset.x) > absf(offset.y) else Vector2(0, signf(offset.y))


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
	for tier in range(1, CONFIG.tiers.size() + 1):
		await open_level(tier, tier)
		var layout := Dungeon.run.layout
		var where := "Tier %d: " % tier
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
	check(await until(func() -> bool: return exits().size() == 1), "nach der Belohnung öffnet sich der Ausgang")
	await take_exit()


## Erst vom Ausgang herunter, dann hinein.
func take_exit() -> Hub:
	await walk(dungeon.player.global_position + Vector2(0, 40))
	dungeon.player.move_input = Vector2.UP
	return await wait_for_hub()


## Wartet, bis man im Hub steht und wieder steuern kann.
func wait_for_hub() -> Hub:
	var arrived := await until(func() -> bool:
		return current_scene is Hub and current_scene.is_node_ready() \
			and not LoadingScreen.is_loading(), 3000)
	check(arrived, "Hub öffnet sich")
	dungeon = null
	var hub := current_scene as Hub
	hub.set_physics_process(false)
	return hub


## Läuft im Hub ins Portal, wählt dort [param button] und wartet auf den Dungeon.
func start_from_hub(hub: Hub, button: Callable) -> void:
	for goal: Vector2 in [Hub.START, Hub.PORTAL]:
		await until(func() -> bool:
			var way := goal - hub.player.global_position
			hub.player.move_input = way.limit_length(1.0)
			return way.length() < 3.0 or paused)
	check(hub.menu.visible, "Portal öffnet die Auswahl")
	(button.call() as Button).pressed.emit()
	await _wait_for_scene(hub)


## Hub, Dungeon, Sieg und wieder Hub, zweimal hintereinander und mit gespeichertem Stand.
func test_whole_loop_twice() -> void:
	use_test_save()
	change_scene_to_file("res://levels/hub/hub.tscn")
	var hub := await wait_for_hub()
	var weapons := WeaponRoster.WEAPONS.values()
	for round: int in [1, 2]:
		var where := "Runde %d: " % round
		var weapon: WeaponData = weapons[round - 1]
		var stand: WeaponStand = hub.stands[round - 1]
		check(stand.is_unlocked() and not hub.stands[round].is_unlocked(), where + "Waffen frei")
		# Der Weg dorthin steht in run_hub_tests.gd.
		hub.player.global_position = stand.global_position
		check(await until(func() -> bool: return hub.player.weapon == weapon, 30), where + "Waffe genommen")
		hub.player.global_position = Hub.START
		await start_from_hub(hub, func() -> Button: return hub.menu.tier_button(round))
		check(Dungeon.run.layout.tier == round, where + "Tier %d" % round)
		check(dungeon.player.weapon == weapon and Dungeon.run.weapon == weapon, where + "gewählte Waffe")
		check(dungeon.player.max_health == 40 + 10 * round, where + "HP")
		check(dungeon.player.is_warping(), where + "erscheint aus dem Portal")
		await until(func() -> bool: return not dungeon.player.is_warping(), 60)
		await beat_boss()
		check(await until(func() -> bool: return not exits().is_empty()), where + "Ausgang öffnet sich")
		hub = await take_exit()
		check(hub.player.is_warping(), where + "kommt aus dem Portal im Hub")
		check(await until(func() -> bool: return not hub.player.is_warping(), 60), where + "und ist dann da")
		await until(func() -> bool: return false, 30)
		check(not hub.menu.visible, where + "Auswahl springt nicht von selbst auf")
		check(hub.player.weapon == weapon and hub.player.max_health == 50 + 10 * round, where + "Stand im Hub")
		check(hub.stands[round].is_unlocked(), where + "neue Waffe steht im Raum")
		check(SaveGame.progress.xp_of(weapon) == round, where + "XP für die benutzte Waffe")
		check(SaveGame.load_run() == null, where + "nichts fortzusetzen")
		SaveGame.use_file(save_path)
		check(SaveGame.progress.highest_open_tier() == round + 1, where + "gespeichert")
	DirAccess.remove_absolute(save_path)


## Das Portal im Startraum gibt den Dungeon auf.
func test_way_out_ends_the_run() -> void:
	use_test_save()
	Dungeon.run = null
	change_scene_to_file(SCENE)
	await _wait_for_scene(dungeon)
	check(SaveGame.load_run() != null, "Lauf ist gespeichert")
	await walk(dungeon.player.global_position + Dungeon.HUB_PORTAL_OFFSET, 200)
	var hub := await wait_for_hub()
	check(SaveGame.load_run() == null, "Lauf ist beendet")
	check(hub.player.is_warping(), "kommt aus dem Portal im Hub")
	SaveGame.use_file(save_path)
	check(SaveGame.load_run() == null and SaveGame.progress.cleared_tiers.is_empty(), "auch nach dem Neuladen")
	DirAccess.remove_absolute(save_path)


# --- Belohnung und Speichern ---

## Eigene Datei je Prozess, damit parallele Tests sich nicht stören.
var save_path := "user://dungeon_test_%d.json" % OS.get_process_id()


## Speichert ab jetzt wirklich, in eine leere Datei.
func use_test_save() -> void:
	DirAccess.remove_absolute(save_path)
	SaveGame.use_file(save_path)


## Wie ein Neuladen der Seite: Nur die Datei bleibt übrig. Danach geht es im Hub weiter.
func reload_page() -> void:
	SaveGame.use_file(save_path)
	Dungeon.run = null
	dungeon = null
	change_scene_to_file("res://levels/hub/hub.tscn")
	var hub := await wait_for_hub()
	await start_from_hub(hub, func() -> Button: return hub.menu.get_node("%Resume"))


func exits() -> Array:
	return dungeon.current.get_children().filter(func(node: Node) -> bool: return node is Portal)


func reward_show() -> RewardShow:
	var found := dungeon.find_children("*", "RewardShow", true, false)
	return found[0] if found else null


## Stellt sich zum Endboss und besiegt ihn.
func beat_boss() -> void:
	var plan := Dungeon.run.layout.first_of(Kind.BOSS)
	dungeon.player.global_position = plan.center
	await until(func() -> bool: return dungeon.current.plan == plan)
	await fight()


## Der erste Sieg in einem Tier bringt HP, der zweite nicht, und beide XP.
func test_win_is_rewarded() -> void:
	use_test_save()
	var sword := WeaponRoster.first()
	var health := [50, 60, 60]
	for win: int in [1, 2]:
		Dungeon.start_new(win, 1)
		var old: Variant = dungeon
		change_scene_to_file(SCENE)
		await _wait_for_scene(old)
		var player := dungeon.player
		var hud: Hud = dungeon.get_node("Interface/Hud")
		check(player.max_health == health[win - 1] and player.health == player.max_health,
			"Sieg %d: beginnt mit %d HP" % [win, health[win - 1]])
		player.health = 12
		await beat_boss()
		check(player.max_health == health[win], "Sieg %d: danach %d HP" % [win, health[win]])
		check(player.health == (60 if win == 1 else 12), "nur die HP-Belohnung heilt, und zwar voll")
		check(SaveGame.progress.xp_of(sword) == win, "Sieg %d: XP" % win)
		check(FileAccess.get_file_as_string(save_path).contains('"run": {}'), "Lauf ist sofort beendet")
		check(not player.receive_hit(AttackData.new(), Vector2.ZERO), "nach dem Sieg unverwundbar")
		check(exits().is_empty() and reward_show() != null, "erst die Belohnung, dann der Ausgang")
		var seen: Array[String] = []
		var show := reward_show()
		show.health_arrived.connect(func() -> void: seen.append("health"))
		show.level_gained.connect(func() -> void: seen.append("level"))
		show.weapon_shown.connect(func() -> void: seen.append("weapon"))
		if win == 1:
			check(hud.player_bar() == Hud.health_bar(50), "Balken ist noch kurz")
			check(player.health - hud.pending_healing == 12, "und zeigt noch die alten HP")
		check(await until(func() -> bool: return not exits().is_empty()), "Ausgang öffnet sich")
		check(seen == (["health", "weapon"] if win == 1 else ["level", "weapon"]),
			"Sieg %d: Reihenfolge ist %s" % [win, seen])
		check(hud.player_bar() == Hud.health_bar(health[win]), "Balken ist gewachsen")
		check(hud.pending_healing == 0.0, "Balken zeigt die echten HP")
		# Nach dem Sieg noch einen Raum betreten darf den Lauf nicht zurückbringen.
		dungeon._save()
		SaveGame.use_file(save_path)
		check(SaveGame.load_run() == null, "Lauf bleibt beendet")
	DirAccess.remove_absolute(save_path)


func test_weapon_level_raises_damage() -> void:
	SaveGame.win(3, WeaponRoster.first())
	SaveGame.win(4, WeaponRoster.WEAPONS[&"daggers"])
	await open_level(1)
	var player := dungeon.player
	check(player.attack_data.damage == 11, "Schwert auf Level 1")
	check(player.weapon == WeaponRoster.first() and player.weapon.attack.damage == 10,
		"die Waffe selbst bleibt unverändert")
	player.weapon = WeaponRoster.WEAPONS[&"daggers"]
	check(player.attack_data.damage == 12, "Dolche auf Level 2")
	player.weapon = WeaponRoster.WEAPONS[&"hammer"]
	check(player.attack_data == player.weapon.attack, "Kriegshammer auf Level 0")


## Wer im selben Moment stirbt wie der Boss, hat nicht gewonnen.
func test_dead_players_do_not_win() -> void:
	await open_level(1, 1)
	dungeon.player.health = 0
	dungeon._on_room_cleared(dungeon.rooms[Dungeon.run.layout.first_of(Kind.BOSS).id])
	check(SaveGame.progress.cleared_tiers.is_empty() and reward_show() == null, "kein Sieg")


func test_run_survives_page_reload() -> void:
	use_test_save()
	SaveGame.progress.weapon = WeaponRoster.WEAPONS[&"spear"]
	await open_level(3)
	var layout := Dungeon.run.layout
	for room in layout.rooms:
		if room.key != RoomPlan.NONE:
			await go_to(room)
	await go_to(layout.first_of(Kind.MINIBOSS))
	var before := Dungeon.run
	await reload_page()
	var run := Dungeon.run
	check(run != before and run.layout.fingerprint() == layout.fingerprint(), "derselbe Dungeon")
	check(run.keys == before.keys and run.opened_locks == before.opened_locks and run.keys.size() == 1,
		"Schlüssel und Schlösser")
	check(run.visited == before.visited and run.miniboss_beaten, "Räume und Miniboss")
	check(dungeon.player.weapon == WeaponRoster.WEAPONS[&"spear"], "Waffe")
	check(dungeon.current.plan.kind == Kind.START, "steht am Eingang")
	DirAccess.remove_absolute(save_path)


## Eine Waffe pro Dungeon, auch nach dem Tod.
func test_weapon_stays_for_the_whole_dungeon() -> void:
	SaveGame.progress.weapon = WeaponRoster.WEAPONS[&"spear"]
	await open_level(1)
	var spear := WeaponRoster.WEAPONS[&"spear"]
	check(dungeon.player.weapon == spear, "die im Hub gewählte")
	var hit := AttackData.new()
	hit.damage = 999
	var old := dungeon
	dungeon.player.receive_hit(hit, Vector2.ZERO)
	await _wait_for_scene(old)
	check(dungeon.player.weapon == spear, "bleibt nach dem Tod")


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


## Allein liegt eine Belohnung mitten im Raum, zu zweit links und rechts davon.
func test_rewards_are_centered() -> void:
	await open_level(1)
	var room := dungeon.rooms[0]
	var pair := [-Dungeon.PAIR_OFFSET, Dungeon.PAIR_OFFSET]
	for case: Array in [[Kind.COMBAT, RoomPlan.NONE, [Vector2.ZERO]], [Kind.COMBAT, 0, pair],
			[Kind.ITEM, RoomPlan.NONE, [Vector2.ZERO]], [Kind.ITEM, 0, [Vector2.ZERO]],
			[Kind.MINIBOSS, RoomPlan.NONE, [Vector2.ZERO]]]:
		room.plan.kind = case[0]
		room.plan.key = case[1]
		Dungeon.run.keys.clear()
		if case[0] == Kind.MINIBOSS:
			dungeon._place_heart(room, Pickup.LARGE_HEAL)
		else:
			dungeon._place_reward(room)
		var spots: Array = []
		for node in room.get_children():
			if node is Pickup:
				spots.append((node as Pickup).position)
				node.free()
		check(spots == case[2], "Raumart %d, Schlüssel %d: Belohnung bei %s" % [case[0], case[1], spots])


## Anteile vom vollen Leben, und bei vollem Leben bleibt der Kern liegen.
func test_cores_heal_a_share() -> void:
	await open_level(1)
	var player := dungeon.player
	for case: Array in [[Pickup.SMALL_HEAL, 50, 10, 20], [Pickup.LARGE_HEAL, 50, 10, 48],
			[Pickup.SMALL_HEAL, 70, 10, 24], [Pickup.LARGE_HEAL, 250, 10, 198],
			[Pickup.LARGE_HEAL, 50, 40, 50]]:
		player.max_health = case[1]
		player.health = player.max_health
		dungeon._place_heart(dungeon.current, case[0])
		var core := dungeon.current.get_children().filter(
			func(node: Node) -> bool: return node is Pickup).back() as Pickup
		player.global_position = core.global_position
		await until(func() -> bool: return false, 5)
		check(is_instance_valid(core), "bei vollem Leben bleibt der Kern liegen")
		player.health = case[2]
		await until(func() -> bool: return not is_instance_valid(core), 30)
		check(player.health == case[3], "%d von %d, Kern %s: danach %d statt %d" % [
			case[2], case[1], case[0], player.health, case[3]])


func test_health_bar_grows() -> void:
	check(Hud.health_bar(50).size.x == 70, "70 breit bei 50")
	check(Hud.health_bar(60).size.x == 75, "je 10 Leben 5 mehr")
	check(Hud.health_bar(250).size.x == 170, "170 breit bei 250")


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
	check(dungeon.player.health == 50, "volle Leben")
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
	Dungeon.start_new(3, TIER)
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


## In jedem Raum mit Hindernissen finden Steinwächter und Boss zum Spieler.
## Die Zeit reicht auch, wenn der Laser unterwegs mehrmals trifft und das Bild kurz anhält.
func test_enemies_find_the_player() -> void:
	for template in CONFIG.templates:
		if template.spawns.is_empty() or not (template.walls or template.low_walls):
			continue
		var plan := RoomPlan.new()
		plan.template = template
		plan.kind = Kind.TRAVEL
		await open_level(1)
		var player := dungeon.player
		# Weit weg vom Level, damit nichts anderes stört.
		plan.center = Vector2(5000, 5000)
		var room := DungeonRoom.new()
		room.plan = plan
		room.player = player
		room.actors = player.get_parent()
		dungeon.current = room
		var old := dungeon
		dungeon.get_node("Screen/World/Rooms").add_child(room)
		dungeon = null
		for i in template.spawns.size():
			var goal := plan.center + template.spawns[(i + 1) % template.spawns.size()]
			for name: StringName in [&"melee", BossRoster.mini(BossRoster.bodies()[0])]:
				var foe := EnemyRoster.create(name, plan.center + template.spawns[i])[0]
				foe.arena = plan.rect()
				foe.nav = room.nav
				foe.collision_mask |= DungeonRoom.ENEMY_BARRIER
				room.actors.add_child(foe)
				player.global_position = goal
				check(await until(func() -> bool:
					player.global_position = goal
					# Nur der Weg zählt, nicht der Kampf.
					player.health = 990
					return foe.global_position.distance_to(goal) < 45 and foe.can_reach(player), 1000),
					"%s: %s kommt von %s zu %s" % [template.resource_path.get_file(), name,
						template.spawns[i], goal - plan.center])
				foe.free()
		dungeon = old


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
