extends SceneTree
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_tests.gd
## Spielt Szenen im echten Raum durch und endet mit Code 1, wenn etwas fehlschlägt.

const ROOM := "res://levels/combat_room.tscn"

var _failures := 0
var _checks := 0
var room: CombatRoom
var player: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for method in get_method_list():
		if not method.name.begins_with("test_"):
			continue
		CombatRoom.is_choosing = false
		change_scene_to_file(ROOM)
		while current_scene == null or not current_scene.is_node_ready() or current_scene == room:
			await process_frame
		room = current_scene
		player = room.player
		print(method.name)
		await call(method.name)
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("  FEHLER: ", what)


func ticks(count: int) -> void:
	for i in count:
		await physics_frame


## Wartet, bis [param condition] stimmt, höchstens [param limit] Ticks.
func until(condition: Callable, limit := 600) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return false


## Nimmt dem Raum die Steuerung ab, damit der Test sie übernimmt.
func take_control() -> void:
	room.set_physics_process(false)


func enemy() -> Enemy:
	return get_first_node_in_group("enemies")


## Stellt den Gegner neben den Spieler, der sich dabei nicht wehrt.
func place_enemy(offset: Vector2) -> Enemy:
	var foe := enemy()
	foe.global_position = player.global_position + offset
	return foe


func test_attack_shape() -> void:
	var data := AttackData.new()
	data.reach = 30
	data.arc_degrees = 90
	check(data.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(30, 0), 7), "Treffer voraus")
	check(data.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(36, 0), 7), "Treffer am Rand")
	check(not data.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(38, 0), 7), "zu weit weg")
	check(not data.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(-20, 0), 7), "hinter dem Rücken")
	check(not data.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(0, 25), 7), "seitlich daneben")


func test_aim_assist() -> void:
	var foe := place_enemy(Vector2(40, 15))
	var at := player.global_position
	var foes: Array[Actor] = [foe]
	var to_foe := at.direction_to(foe.global_position)
	check(AimAssist.pick_direction(at, Vector2.RIGHT, Vector2.UP, foes).is_equal_approx(to_foe),
		"zieht zum Gegner in Laufrichtung")
	check(AimAssist.pick_direction(at, Vector2.LEFT, Vector2.UP, foes) == Vector2.LEFT,
		"ignoriert Gegner im Rücken beim Laufen")
	check(AimAssist.pick_direction(at, Vector2.ZERO, Vector2.LEFT, foes).is_equal_approx(to_foe),
		"findet im Stehen Gegner in jeder Richtung")
	foe.global_position = at + Vector2(200, 0)
	check(AimAssist.pick_direction(at, Vector2.ZERO, Vector2.UP, foes) == Vector2.UP,
		"ohne Gegner in Blickrichtung")


func test_player_attack_hits_once() -> void:
	take_control()
	var foe := place_enemy(Vector2(28, 0))
	player.press_attack()
	await ticks(2)
	check(player.attack.phase == AttackRunner.Phase.WINDUP, "beginnt mit Ausholen")
	check(foe.health == foe.max_health, "Ausholen macht keinen Schaden")
	await until(func() -> bool: return not player.attack.is_running())
	check(foe.health == foe.max_health - player.weapon.attack.damage, "genau ein Treffer pro Angriff")


## Jede Waffe trifft bis an ihre Reichweite genau einmal mit ihrem Schaden.
func test_every_weapon_hits_once() -> void:
	take_control()
	for weapon: WeaponData in WeaponRoster.weapons.values():
		player.weapon = weapon
		var reach := 90.0 if weapon.attack.is_ranged() else weapon.attack.reach + 3.0
		var foe := place_enemy(Vector2(reach, 0))
		foe.set_physics_process(false)
		foe.max_health = 90
		foe.health = 90
		player.global_position = Vector2(200, 176)
		foe.global_position = player.global_position + Vector2(reach, 0)
		player.press_attack()
		await ticks(2)
		check(player.attack.is_running() and not player.can_swap_weapon(),
			"%s: kein Tausch im Schlag" % weapon.title)
		await until(func() -> bool:
			return not player.attack.is_running() and projectiles().is_empty())
		check(foe.health == 90 - weapon.attack.damage,
			"%s: ein Treffer, Gegner hat %d" % [weapon.title, foe.health])


func test_weapon_shapes() -> void:
	var spear := weapon_called("Speer").attack
	check(spear.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(30, 0), 7)
		and spear.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(60, 0), 7), "Speer trifft hintereinander")
	check(not spear.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(30, 20), 7), "Speer ist schmal")
	check(weapon_called("Sense").attack.covers(Vector2.ZERO, Vector2.RIGHT, Vector2(-40, 0), 7),
		"Sense trifft im Rücken")
	check(weapon_called("Kriegshammer").attack.damage >= enemy().max_health, "Hammer fällt einen Nahkämpfer")


func weapon_called(title: String) -> WeaponData:
	for weapon: WeaponData in WeaponRoster.weapons.values():
		if weapon.title == title:
			return weapon
	return null


## Merkt sich statt zu zeichnen, in welcher Reihenfolge die Teile kommen.
class RecordingView extends "res://actors/player/player_view.gd":
	var parts: Array[Texture2D] = []

	func draw_part(texture: Texture2D, _center: Vector2, _tint := Color.WHITE) -> void:
		parts.append(texture)

	## Von unten nach oben: W Waffe, H Hand, K Körper, - alles andere.
	func order() -> String:
		var result := ""
		for part in parts:
			if part is AtlasTexture:
				result += "W"
			elif part == FIST:
				result += "H"
			else:
				result += "K" if part in [BODY_FRONT, BODY_BACK] else "-"
		return result

	func _has_bolt() -> bool:
		return false


func test_carried_weapon_layers() -> void:
	take_control()
	player.set_physics_process(false)
	var view := RecordingView.new()
	player.add_child(view)
	view.set_process(false)
	for weapon: WeaponData in WeaponRoster.weapons.values():
		player.weapon = weapon
		for step in 8:
			player.facing = Vector2.from_angle(step * TAU / 8.0)
			var orders := {}
			for phase in 12:
				view._walk = phase * TAU / 12.0
				view._weapon_angle = view._carry_angle(1.0)
				view.parts.clear()
				view._draw_figure(Color.WHITE)
				orders[view.order()] = true
			var where := "%s, Richtung %d" % [weapon.title, step]
			check(orders.size() == 1, where + ": Reihenfolge bleibt beim Laufen gleich")
			var order: String = orders.keys()[0]
			check(order.count("W") == (2 if weapon.paired else 1), where + ": Waffe wird gezeichnet")
			for i in order.length():
				var above := order.substr(i)
				check(above.count("W") <= above.count("H"), where + ": Hand über der Waffe")
			if weapon.paired:
				continue
			var in_front := order.find("W") > order.find("K")
			var shoots := weapon.style == WeaponData.Style.SHOT
			match step:
				0: check(in_front, where + ": rechts vor dem Körper")
				4: check(in_front == shoots, where + ": geschultert links hinter dem Körper")
				6: check(in_front != shoots, where + ": oben auf dem Rücken oder verdeckt")
	view.free()


func test_bow_aims_only_at_reachable_targets() -> void:
	take_control()
	player.weapon = weapon_called("Bogen")
	var foe := enemy()
	foe.set_physics_process(false)
	player.global_position = CombatRoom.PILLARS[0] + Vector2(-60, 0)
	foe.global_position = CombatRoom.PILLARS[0] + Vector2(60, 0)
	await ticks(2)
	check(player._aim_targets().is_empty(), "zielt nicht durch Säulen")
	foe.global_position = player.global_position + Vector2(0, 150)
	await ticks(2)
	check(player._aim_targets().size() == 1, "zielt weit bei freier Sicht")
	var hits := [0]
	player.landed_hit.connect(func(_target: Actor) -> void: hits[0] += 1)
	player.press_attack()
	check(await until(func() -> bool: return projectiles().size() == 1, 60), "schießt einen Pfeil")
	check(await until(func() -> bool: return hits[0] == 1, 120), "Pfeil gibt Trefferfeedback")


func test_early_input_is_buffered() -> void:
	take_control()
	player.press_attack()
	await until(func() -> bool: return player.attack.phase == AttackRunner.Phase.RECOVERY)
	player.press_attack()
	await until(func() -> bool: return player.attack.phase != AttackRunner.Phase.RECOVERY)
	await ticks(3)
	check(player.attack.phase == AttackRunner.Phase.WINDUP, "zweiter Angriff folgt")


func test_enemy_warns_then_hits() -> void:
	take_control()
	var foe := place_enemy(Vector2(26, 0))
	check(await until(func() -> bool: return foe.attack.is_running()), "Gegner greift an")
	var warned := 0
	while foe.attack.phase == AttackRunner.Phase.WINDUP:
		check(player.health == player.max_health, "kein Schaden während der Ankündigung")
		warned += 1
		await physics_frame
	check(warned >= 24, "mindestens 0,4 s Vorwarnung, waren %d Ticks" % warned)
	await until(func() -> bool: return player.health < player.max_health, 30)
	check(player.health == player.max_health - 10, "Stehenbleiben kostet 10 Leben")


func test_dodge_avoids_hit() -> void:
	take_control()
	var foe := place_enemy(Vector2(26, 0))
	await until(func() -> bool:
		return foe.attack.phase == AttackRunner.Phase.WINDUP and foe.attack.progress() > 0.85)
	player.move_input = Vector2.RIGHT
	player.press_dodge()
	await ticks(2)
	check(player.is_invulnerable(), "unverwundbar beim Ausweichen")
	await until(func() -> bool: return foe.attack.phase == AttackRunner.Phase.RECOVERY)
	check(player.health == player.max_health, "Rolle durch den Gegner vermeidet den Treffer")
	check(player.global_position.x > foe.global_position.x, "Spieler rollt durch den Gegner")


func test_dodge_cooldown() -> void:
	take_control()
	enemy().set_physics_process(false)
	player.press_dodge()
	await ticks(2)
	check(player.is_dodging(), "erste Rolle")
	await ticks(60)
	player.press_dodge()
	await ticks(3)
	check(not player.is_dodging(), "nach 1 s noch nicht bereit")
	await until(func() -> bool: return player.dodge_charge() >= 1.0)
	player.press_dodge()
	await ticks(2)
	check(player.is_dodging(), "nach dem Cooldown wieder bereit")


## Rollt nach rechts und hält die Taste, bis der Spieler rennt.
func start_sprint() -> void:
	take_control()
	enemy().set_physics_process(false)
	enemy().global_position = Vector2(40, 40)
	player.move_input = Vector2.RIGHT
	player.dodge_held = true
	player.press_dodge()
	await until(player.is_dodging, 10)
	await until(func() -> bool: return not player.is_dodging(), 30)


func test_sprint_after_dodge() -> void:
	await start_sprint()
	check(player.is_sprinting(), "gehalten geht die Rolle ins Rennen über")
	await ticks(2)
	check(player.velocity.length() < player.speed * 1.1, "Rennen beginnt mit normalem Tempo")
	await ticks(43)
	var halfway := (player.speed + player.sprint_speed) / 2.0
	check(absf(player.velocity.length() - halfway) < 5.0, "nach der halben Zeit halb aufgebaut")
	# Zurück, bevor die Wand kommt. Der Richtungswechsel behält das Tempo.
	player.move_input = Vector2.LEFT
	await ticks(50)
	check(is_equal_approx(player.velocity.length(), player.sprint_speed), "nach 1,5 s volles Tempo")
	player.dodge_held = false
	await ticks(2)
	check(not player.is_sprinting(), "Loslassen beendet das Rennen")
	player.dodge_held = true
	await ticks(2)
	check(not player.is_sprinting(), "ohne neue Rolle kein Rennen")


func test_dodge_and_sprint_kick_up_dust() -> void:
	take_control()
	enemy().set_physics_process(false)
	enemy().global_position = Vector2(40, 40)
	var count := func() -> int: return room.find_children("*", "Effect", true, false).size()
	player.move_input = Vector2.RIGHT
	await ticks(30)
	check(count.call() == 0, "Laufen staubt nicht")
	player.press_dodge()
	await until(player.is_dodging, 10)
	check(count.call() == 1, "die Rolle wirbelt einmal Staub auf")
	await until(func() -> bool: return not player.is_dodging(), 30)
	check(await until(func() -> bool: return count.call() == 0, 60), "der Staub der Rolle verschwindet")
	player.move_input = Vector2.LEFT
	await until(func() -> bool: return player.dodge_charge() >= 1.0)
	player.global_position = Vector2(230, 176)
	player.dodge_held = true
	player.press_dodge()
	await until(player.is_sprinting, 60)
	check(await until(func() -> bool: return count.call() >= 2, 60), "Rennen staubt bei jedem Schritt")
	player.move_input = Vector2.ZERO
	check(await until(func() -> bool: return count.call() == 0, 60), "im Stehen legt sich der Staub")


func test_sprint_holds_dodge_cooldown() -> void:
	await start_sprint()
	var charge := player.dodge_charge()
	await ticks(20)
	check(player.is_sprinting() and is_equal_approx(player.dodge_charge(), charge),
		"Cooldown steht beim Rennen")
	player.dodge_held = false
	await ticks(20)
	check(player.dodge_charge() > charge, "Cooldown läuft nach dem Rennen")


func test_hit_right_after_dodge_does_not_stun() -> void:
	await start_sprint()
	await ticks(20)
	player.receive_hit(AttackData.new(), Vector2.ZERO)
	check(player.health == player.max_health - 10 and not player.is_stunned(),
		"Treffer kurz nach der Rolle schadet, macht aber nicht benommen")


func test_touching_enemy_hurts_only_while_sprinting() -> void:
	await start_sprint()
	var foe := place_enemy(Vector2(20, 0))
	await ticks(20)
	check(player.is_sprinting() and player.health == player.max_health,
		"Berühren kurz nach der Rolle schadet nicht")
	check(await until(player.is_stunned, 60), "Berühren beim Rennen macht benommen")
	check(player.health == player.max_health - 10, "Berühren beim Rennen kostet 10 Leben")
	await until(func() -> bool: return not player.is_stunned())
	foe.global_position = player.global_position + Vector2(20, 0)
	await ticks(40)
	check(player.global_position.distance_to(foe.global_position) < 17.0, "läuft gegen den Gegner")
	check(player.health == player.max_health - 10, "Berühren beim Laufen schadet nicht")


## Rennt an einer langen Wand über dem Spieler, [param degrees] ist der Winkel zu ihr.
func sprint_along_wall(degrees: float) -> void:
	await start_sprint()
	var shape := CollisionShape2D.new()
	shape.shape = RectangleShape2D.new()
	shape.shape.size = Vector2(2000, 20)
	var wall := StaticBody2D.new()
	wall.add_child(shape)
	wall.position = player.position + Vector2(0, -30)
	player.add_sibling(wall)
	player.move_input = Vector2.RIGHT.rotated(-deg_to_rad(degrees))
	await until(func() -> bool: return player.get_slide_collision_count() > 0, 60)
	check(player.get_slide_collision_count() > 0, "erreicht die Wand bei %d Grad" % degrees)
	await ticks(2)


func test_wall_ends_sprint() -> void:
	await sprint_along_wall(90)
	check(not player.is_sprinting(), "frontal gegen die Wand endet das Rennen")
	check(not player.is_stunned() and player.health == player.max_health,
		"die Wand macht nicht benommen und kostet kein Leben")


func test_slanted_wall_ends_sprint() -> void:
	await sprint_along_wall(45)
	check(not player.is_sprinting(), "schräg gegen die Wand endet das Rennen")
	var from := player.global_position
	await ticks(10)
	var pace := player.global_position.distance_to(from) * 6.0
	check(pace > 10.0 and pace <= player.speed, "gleitet höchstens im Lauftempo an der Wand entlang")


func test_grazing_wall_keeps_sprint() -> void:
	await sprint_along_wall(15)
	check(player.is_sprinting(), "flaches Streifen beendet das Rennen nicht")


func test_dodge_button_says_sprint() -> void:
	var controls := room._controls
	enemy().set_physics_process(false)
	Input.action_press("move_right")
	touch(2, controls.dodge_center(), true)
	check(await until(func() -> bool: return controls.sprinting, 40), "Knopf zeigt Sprint")
	touch(2, Vector2.ZERO, false)
	await ticks(2)
	check(not controls.sprinting, "Knopf zeigt wieder Rolle")
	Input.action_release("move_right")


func test_standing_ends_sprint() -> void:
	await start_sprint()
	player.move_input = Vector2.ZERO
	await ticks(4)
	player.move_input = Vector2.LEFT
	await ticks(2)
	check(player.is_sprinting(), "kurzer Richtungswechsel unterbricht das Rennen nicht")
	player.move_input = Vector2.ZERO
	await ticks(9)
	player.move_input = Vector2.LEFT
	await ticks(2)
	check(not player.is_sprinting(), "Stehenbleiben beendet das Rennen")


func test_attack_ends_sprint() -> void:
	await start_sprint()
	player.press_attack()
	await ticks(2)
	check(player.attack.is_running() and not player.is_sprinting(), "Angriff beendet das Rennen")


func test_hit_while_sprinting_stuns() -> void:
	var hit := AttackData.new()
	await start_sprint()
	await until(player.is_sprint_risky, 60)
	player.receive_hit(hit, player.global_position + Vector2.RIGHT)
	check(player.is_stunned() and not player.is_sprinting(), "Treffer beim Rennen macht benommen")
	# In Spielzeit, denn der Treffer hält die Zeit kurz an.
	await create_timer(1.3).timeout
	var before := player.global_position
	player.press_attack()
	await ticks(3)
	check(player.is_stunned() and not player.attack.is_running(), "benommen ohne Angriff")
	check(player.global_position.is_equal_approx(before), "benommen ohne Bewegung")
	await create_timer(0.25).timeout
	check(not player.is_stunned(), "nach 1,5 s vorbei")
	await ticks(2)
	check(player.velocity.length() > 0.0, "läuft wieder")
	player.receive_hit(hit, Vector2.ZERO)
	check(not player.is_stunned(), "Treffer beim Laufen macht nicht benommen")


## Ersetzt den Nahkämpfer durch einen Schützen.
func place_shooter(offset: Vector2) -> RangedEnemy:
	enemy().free()
	var shooter: RangedEnemy = CombatRoom.RANGED.instantiate()
	shooter.position = player.position + offset
	player.get_parent().add_child(shooter)
	return shooter


func projectiles() -> Array[Node]:
	return player.get_parent().get_children().filter(
		func(node: Node) -> bool: return node is Projectile)


func locked(shooter: RangedEnemy) -> bool:
	return shooter.attack.is_running() and shooter.has_locked_aim()


func test_shooter_hits_standing_player() -> void:
	take_control()
	place_shooter(Vector2(100, 0))
	check(await until(func() -> bool: return projectiles().size() == 1), "schießt")
	check(player.health == player.max_health, "Schaden erst beim Einschlag")
	await until(func() -> bool: return projectiles().is_empty(), 120)
	check(player.health == player.max_health - 10, "Stehenbleiben kostet 10 Leben")


func test_shooter_misses_moving_player() -> void:
	take_control()
	var shooter := place_shooter(Vector2(100, 0))
	await until(locked.bind(shooter))
	player.move_input = Vector2.DOWN
	await until(func() -> bool: return projectiles().size() == 1)
	await until(func() -> bool: return projectiles().is_empty(), 240)
	check(player.health == player.max_health, "Zur Seite laufen reicht ohne Rolle")


func test_shooter_needs_clear_line() -> void:
	take_control()
	var shooter := place_shooter(Vector2.ZERO)
	player.global_position = CombatRoom.PILLARS[0] + Vector2(-40, 0)
	shooter.global_position = CombatRoom.PILLARS[0] + Vector2(40, 0)
	await ticks(1)
	check(not shooter.has_clear_line(player.global_position), "Säule verdeckt die Sicht")
	check(await until(func() -> bool: return shooter.attack.is_running(), 400), "sucht freie Sicht")
	check(shooter.has_clear_line(player.global_position), "schießt nicht durch Säulen")


func test_shooter_keeps_distance() -> void:
	take_control()
	var shooter := place_shooter(Vector2(40, 0))
	player.set_physics_process(false)
	await ticks(400)
	var distance := shooter.global_position.distance_to(player.global_position)
	check(distance >= 78 and distance <= 120, "hält Abstand, ist %d" % distance)


func test_projectile_stops_at_wall() -> void:
	take_control()
	var shooter := place_shooter(Vector2(100, 0))
	await until(func() -> bool: return projectiles().size() == 1)
	shooter.free()
	player.global_position = Vector2(20, 330)
	check(await until(func() -> bool: return projectiles().is_empty(), 200), "Wand stoppt Projektil")


func test_waves_grow() -> void:
	take_control()
	var hit := AttackData.new()
	hit.damage = 999
	for expected in [1, 2, 3, 3]:
		check(room._alive == expected, "Welle %d hat %d Gegner" % [room.wave, expected])
		var wave := room.wave
		for foe in get_nodes_in_group("enemies"):
			foe.receive_hit(hit, player.global_position)
		check(await until(func() -> bool: return room.wave > wave), "nächste Welle kommt")
		await ticks(30)


func test_player_stays_inside_and_centered() -> void:
	take_control()
	enemy().set_physics_process(false)
	var screen := room.get_viewport_rect().size
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		player.move_input = corner.normalized()
		await ticks(330)
		check(Rect2(Vector2.ZERO, CombatRoom.SIZE).has_point(player.global_position), "bleibt im Raum")
		var target := CombatRoom.SIZE / 2 + corner * (CombatRoom.SIZE / 2 - Vector2(8, 8))
		check(player.global_position.distance_to(target) < 6, "erreicht Ecke %s" % corner)
		var from_center := (player.get_global_transform_with_canvas().origin - screen / 2).abs()
		check(from_center.x < 30 and from_center.y < 35, "bleibt mittig, Abstand %s" % from_center)


func test_enemy_gets_around_pillars() -> void:
	take_control()
	var foe := enemy()
	foe.global_position = CombatRoom.PILLARS[0] + Vector2(-40, 1)
	player.global_position = CombatRoom.PILLARS[0] + Vector2(50, 0)
	check(await until(func() -> bool: return foe.attack.is_running(), 300), "erreicht den Spieler")


func test_boss_buttons() -> void:
	var hit := AttackData.new()
	hit.damage = 999
	for index: int in [CombatRoom.Encounter.MINIBOSS, CombatRoom.Encounter.BOSS]:
		var expected := "Boss" if index == CombatRoom.Encounter.BOSS else "Miniboss"
		await choose_boss(index)
		take_control()
		check(get_nodes_in_group("enemies").size() == 1, "genau ein Gegner")
		var boss := enemy()
		check(boss.name == expected, "%s erscheint, ist %s" % [expected, boss.name])
		check(not player.attack.is_running(), "Knopf löst keinen Angriff aus")
		place_enemy(Vector2(34, 0))
		check(await until(func() -> bool: return player.health < player.max_health, 600), "Boss trifft")
		var old := room.get_instance_id()
		boss.receive_hit(hit, player.global_position)
		await until_reloaded(old)
		check(enemy().name == expected, "nach dem Sieg derselbe Kampf")
		check(room.player.health == room.player.max_health, "mit vollen Leben")
	await choose_encounter(CombatRoom.Encounter.WAVES)
	check(room.wave == 1 and enemy() is MeleeEnemy and enemy().max_health == 24, "zurück zu den Wellen")


func choose_encounter(index: int) -> void:
	var old := room.get_instance_id()
	room._menu.open(true)
	await tap(room._menu.get_child(index))
	await until_reloaded(old)


## Klappt die Liste auf und startet den Steinkoloss, als Endboss mit dem Kopf Ansturm.
func choose_boss(index: int) -> void:
	var picker := room._menu
	picker.open(true)
	var old := room.get_instance_id()
	await tap(picker.get_child(index))
	var list: Container = picker._lists[index]
	check(list.visible, "Liste erscheint")
	await tap(list.get_child(1).get_child(0) if index == CombatRoom.Encounter.MINIBOSS
		else list.get_child(1).get_child(3).get_child(1))
	await until_reloaded(old)


func test_menu_stops_the_game() -> void:
	CombatRoom.is_choosing = true
	var old := room.get_instance_id()
	reload_current_scene()
	await until_reloaded(old)
	check(room._menu.is_open and paused, "beginnt mit dem Menü")
	check(enemy() == null and room.wave == 0, "noch kein Gegner")
	check(not room._menu._arrow.visible, "kein Kampf, in den man zurück könnte")
	old = room.get_instance_id()
	await tap(room._menu.get_child(CombatRoom.Encounter.WAVES))
	await until_reloaded(old)
	check(not room._menu.is_open and not paused and enemy() != null, "Auswahl startet den Kampf")
	check(not room._menu._choices[0].visible and room._menu._arrow.visible, "nur der Pfeil bleibt")

	await ticks(60)
	await tap(room._menu._arrow)
	check(room._menu.is_open and paused, "Pfeil öffnet das Menü")
	check(not player.attack.is_running(), "und löst keinen Angriff aus")
	var at := enemy().global_position
	await ticks(30)
	check(enemy().global_position == at, "Gegner steht still")
	paused = false
	await process_frame
	await process_frame
	check(paused, "auch wenn das Handy gedreht wird")
	await tap(room._menu._arrow)
	check(not room._menu.is_open and not paused, "Pfeil führt zurück in den Kampf")
	check(await until(func() -> bool: return enemy().global_position != at, 60), "der weitergeht")


## Tippt den Knopf wie ein Finger an, also durch die normale Eingabekette.
func tap(button: Button) -> void:
	await process_frame
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = root.get_final_transform() * button.get_global_rect().get_center()
	event.global_position = event.position
	for pressed: bool in [true, false]:
		event = event.duplicate()
		event.pressed = pressed
		root.push_input(event)
		await process_frame


func until_reloaded(old: int) -> void:
	check(await until(func() -> bool:
		return current_scene != null and current_scene.get_instance_id() != old \
			and not LoadingScreen.is_loading(), 300), "Raum lädt neu")
	await ticks(2)
	room = current_scene
	player = room.player


func test_loading_screen() -> void:
	var old := room.get_instance_id()
	LoadingScreen.open(self, ROOM)
	LoadingScreen.open(self, "res://ui/main_menu.tscn")
	var screen := LoadingScreen._current
	check(current_scene == null and LoadingScreen.is_loading(), "die alte Szene ist sofort weg")
	check(screen._black.color == Color.BLACK, "der Hintergrund ist schwarz")
	var seen: Array[float] = []
	var ran_early := false
	while LoadingScreen.is_loading() and seen.size() < 2000:
		seen.append(screen._shown)
		if current_scene is CombatRoom:
			ran_early = ran_early or current_scene.can_process()
		await process_frame
	var sorted := seen.duplicate()
	sorted.sort()
	check(seen == sorted and seen.size() > 5, "der Balken läuft nur vorwärts")
	check(screen._shown == 1.0, "und wird voll")
	check(not ran_early, "der Raum steht still, solange man ihn nicht sieht")
	check(current_scene is CombatRoom and current_scene.get_instance_id() != old, "ein zweiter Aufruf zählt nicht")
	check(current_scene.can_process(), "beim Aufblenden läuft der Raum")
	check(screen._black.color.a > 0.9, "aufgeblendet wird von Schwarz")
	check(await until(func() -> bool: return not is_instance_valid(LoadingScreen._current), 120), "danach ist der Ladebalken weg")
	room = current_scene
	player = room.player


func test_hit_feedback() -> void:
	take_control()
	player.receive_hit(AttackData.new(), Vector2.ZERO)
	check(Engine.time_scale < 1.0, "Trefferpause beginnt")
	check(room.camera._shake == HitFeedback.HURT_SHAKE, "Kamera wackelt")
	check(await until(func() -> bool: return Engine.time_scale == 1.0, 60), "Zeit läuft weiter")
	player.landed_hit.emit(player)
	check(Engine.time_scale < 1.0, "auch bei eigenen Treffern")
	await until(func() -> bool: return Engine.time_scale == 1.0, 60)


func test_death_restarts_room() -> void:
	take_control()
	var hit := AttackData.new()
	hit.damage = 999
	var old := room.get_instance_id()
	player.receive_hit(hit, Vector2.ZERO)
	check(player.is_dead(), "Spieler ist besiegt")
	check(await until(func() -> bool:
		return current_scene != null and current_scene.get_instance_id() != old, 240), "Raum startet neu")
	await ticks(2)
	check(Engine.time_scale == 1.0, "Zeit läuft wieder normal")
	check((current_scene as CombatRoom).player.health == 50, "volle Leben")


func test_touch_controls() -> void:
	enemy().set_physics_process(false)
	var controls := room._controls
	touch(0, Vector2(100, 200), true)
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(140, 200)
	controls._unhandled_input(drag)
	check(controls.get_move().is_equal_approx(Vector2.RIGHT), "Joystick nach rechts")
	touch(1, controls.attack_center(), true)
	await ticks(3)
	check(player.attack.is_running(), "zweiter Finger greift an")
	check(player.global_position.x > 230, "läuft gleichzeitig")
	touch(1, Vector2.ZERO, false)
	check(not controls.is_attack_held(), "losgelassen")
	await ticks(40)
	touch(2, controls.dodge_center(), true)
	await ticks(3)
	check(player.is_dodging(), "Rolle")
	check(controls.is_dodge_held(), "Rolle gehalten")
	touch(2, Vector2.ZERO, false)
	check(not controls.is_dodge_held(), "Rolle losgelassen")
	paused = true
	paused = false
	check(controls.get_move() == Vector2.ZERO, "Pause lässt den Joystick los")


func touch(finger: int, at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = at
	event.pressed = pressed
	room._controls._unhandled_input(event)


func sounds() -> CombatSounds:
	return room.get_children().filter(func(node: Node) -> bool: return node is CombatSounds)[0]


## Wie viele Stimmen spielen einen Klang, dessen Datei so beginnt?
func count_playing(sound: String) -> int:
	return sounds().pool._voices.filter(func(voice: AudioStreamPlayer) -> bool:
		return voice.stream and voice.stream.resource_path.get_file().begins_with(sound)).size()


func test_every_combat_sound_exists() -> void:
	var names := ["kill", "hurt", "crash", "stun", "rush", "roll", "step", "run", "death", "plink", "power", "special",
		"click", "menu_open", "menu_close", "enemy_spawn", "enemy_wake", "enemy_jump", "enemy_dig",
		"enemy_ward", "boss_spawn", "boss_jump", "boss_dig"]
	for event: String in DungeonSoundDemo.EVENTS:
		names.append("dungeon_" + event)
	for action: String in EnemySounds.ACTIONS.values() + ["charge"]:
		if action != "rush":
			names.append("enemy_" + action)
	for action: String in EnemySounds.SKILL_ACTIONS.values() + ["charge"]:
		if action != "rush":
			names.append("boss_" + action)
	for weapon: WeaponData in WeaponRoster.weapons.values():
		for kind: String in ["attack_", "hit_", "block_"]:
			names.append(kind + weapon.resource_path.get_file().get_basename())
	for sound: String in names:
		for take in SoundPool.TAKES:
			check(SoundPool.stream(sound, take + 1) != null, "%s %d ist da" % [sound, take + 1])


func test_combat_sounds() -> void:
	take_control()
	var foe := enemy()
	foe.speed = 0.0
	foe._cooldown_left = 100.0
	foe.position = player.position + Vector2(24, 0)
	foe.health = 2 * player.weapon.attack.damage
	# Der Schutz hält länger als der Schlag, jeder Tick davon meldet einen Abpraller.
	foe._ward_left = 0.4
	player.press_attack()
	await ticks(20)
	check(count_playing("attack_sword") == 1, "Schwung zu hören")
	check(count_playing("block_sword") == 1, "ein Schlag prallt nur einmal hörbar ab")
	check(count_playing("hit_") == 0, "ohne Schaden kein Treffer zu hören")
	foe._ward_left = 0.0
	foe.position = player.position + Vector2(24, 0)
	player.press_attack()
	check(await until(func() -> bool: return foe.health == player.weapon.attack.damage, 60), "Schlag trifft")
	check(count_playing("hit_sword") == 1 and count_playing("kill") == 0, "Treffer ohne Trümmer")
	await until(func() -> bool: return not player.attack.is_running(), 60)
	foe.position = player.position + Vector2(24, 0)
	player.press_attack()
	check(await until(foe.is_dead, 60), "Schlag besiegt")
	check(count_playing("kill") == 1, "Trümmer erst beim Zerfall")


func test_stuns_can_be_heard() -> void:
	take_control()
	var foe := enemy()
	await ticks(2)
	foe.stun(1.0)
	check(count_playing("crash") == 1, "Aufprall eines Gegners zu hören")
	foe.shatter()
	check(count_playing("kill") == 1, "Zerfall ohne Schlag des Spielers zu hören")
	await start_sprint()
	await until(player.is_sprint_risky, 60)
	check(count_playing("stun") == 0, "noch nicht benommen")
	player.receive_hit(AttackData.new(), player.global_position + Vector2.RIGHT)
	check(count_playing("stun") == 1 and sounds().pool._urgent.playing, "benommen zu hören")


func test_own_damage_drowns_out_the_rest() -> void:
	take_control()
	var volume := func() -> float:
		return AudioServer.get_bus_volume_db(AudioServer.get_bus_index(SoundPool.BUS))
	var urgent := sounds().pool._urgent
	for i in 2:
		player._hurt_left = 0.0
		player.receive_hit(AttackData.new(), Vector2.ZERO)
		check(urgent.playing and urgent.stream.resource_path.contains("/hurt_"), "eigener Schaden zu hören")
		check(urgent.bus == &"Master" and is_equal_approx(volume.call(), SoundPool.DUCK), "alles andere leiser")
		# Auch wenn danach mehr klingt, als es Stimmen gibt.
		for j in SoundPool.VOICES + 5:
			sounds().pool.play("kill")
		check(urgent.playing, "Ruf wird nicht verdrängt")
		await ticks(5)
	await ticks(60)
	check(is_zero_approx(volume.call()), "danach wieder normal laut")


## Ersetzt den Nahkämpfer durch einen Rammbock, der auf den Spieler zurennt.
func start_charge() -> Charger:
	take_control()
	enemy().free()
	var foe := EnemyRoster.create(&"charger", player.position + Vector2(110, 0))[0] as Charger
	player.get_parent().add_child(foe)
	check(await until(func() -> bool: return foe.attack.phase == AttackRunner.Phase.ACTIVE, 200), "Rammbock rennt los")
	await ticks(3)
	check(count_playing("rush") == 1, "Ansturm zu hören")
	return foe


func rush_volume() -> float:
	for voice in sounds().pool._voices:
		if voice.stream and voice.stream.resource_path.get_file().begins_with("rush"):
			return voice.volume_db
	return 0.0


func test_charge_falls_silent_on_player() -> void:
	await start_charge()
	check(await until(func() -> bool: return player.health < player.max_health, 90), "trifft")
	check(await until(func() -> bool: return rush_volume() < -40.0, 60), "Ansturm verstummt am Spieler")
	check(count_playing("crash") == 0, "kein Aufprall an der Wand")


func test_charge_falls_silent_on_wall() -> void:
	var foe := await start_charge()
	player.position = Vector2(230, 40)
	check(await until(foe.is_stunned, 200), "prallt gegen die Wand")
	check(await until(func() -> bool: return rush_volume() < -40.0, 30), "Ansturm verstummt an der Wand")
	check(count_playing("crash") == 1, "Aufprall zu hören")


func test_enemy_attack_can_be_heard() -> void:
	take_control()
	var foe := enemy()
	foe.position = player.position + Vector2(20, 0)
	check(await until(func() -> bool: return count_playing("enemy_spawn") == 1, 3), "Erscheinen zu hören")
	check(await until(func() -> bool: return foe.attack.is_running(), 120), "Gegner holt aus")
	await ticks(3)
	check(count_playing("enemy_charge") == 1, "Aufladen zu hören")
	check(count_playing("enemy_swing") == 0, "noch kein Schlag")
	await until(func() -> bool: return foe.attack.phase == AttackRunner.Phase.ACTIVE, 60)
	check(count_playing("enemy_swing") == 1, "Schlag zu hören")


func test_player_can_be_heard() -> void:
	take_control()
	enemy().set_physics_process(false)
	enemy().position = Vector2(40, 40)
	player.move_input = Vector2.LEFT
	await ticks(20)
	check(count_playing("step") > 0, "Schritte zu hören")
	player.press_dodge()
	await ticks(3)
	check(count_playing("roll") == 1, "Rolle zu hören")
	player.move_input = Vector2.ZERO
	player.weapon = load("res://actors/player/weapons/bow.tres")
	enemy().free()
	player.facing = Vector2.UP
	await ticks(20)
	player.press_attack()
	check(await until(func() -> bool: return count_playing("plink") == 1, 120), "Pfeil an der Wand zu hören")
	player.health = 1
	player._hurt_left = 0.0
	player.receive_hit(AttackData.new(), Vector2.ZERO)
	check(count_playing("death") == 1, "Tod zu hören")


func test_buttons_click() -> void:
	var played := func(sound: String) -> int:
		return UiSounds._pool._voices.filter(func(voice: AudioStreamPlayer) -> bool:
			return voice.stream and voice.stream.resource_path.get_file().begins_with(sound)).size()
	# Klänge aus früheren Tests stehen noch in den Stimmen.
	for voice in UiSounds._pool._voices:
		voice.stream = null
	var clicks := 0
	room._menu._arrow.pressed.emit()
	check(played.call("menu_open") == 1 and played.call("click") == clicks, "Menü klappt hörbar auf, ohne Klick")
	room._menu._arrow.pressed.emit()
	check(played.call("menu_close") == 1, "Menü klappt hörbar zu")
	var button := Button.new()
	room.add_child(button)
	button.pressed.emit()
	check(played.call("click") == clicks + 1, "Knopf klickt")
