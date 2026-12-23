extends "res://tests/run_tests.gd"
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_enemy_tests.gd
## Mit -- test_name läuft nur dieser Test, so lassen sie sich parallel starten.
## Prüft je Gegner das, was ihn von den anderen unterscheidet.

const Phase := AttackRunner.Phase
const CENTER := Vector2(288, 176)
## So viel Leben, dass kein Test am Tod des Spielers scheitert.
const FULL := 500


func _run() -> void:
	var only := OS.get_cmdline_user_args()
	for method in (get_script() as Script).get_script_method_list():
		if method.name.begins_with(_test_prefix()) \
				and (only.is_empty() or method.name in only):
			await _open_room()
			print(method.name)
			await call(method.name)
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures else 0)


func _test_prefix() -> String:
	return "test_enemy_type_"


## Leerer Raum, der Spieler steht in der Mitte.
func _open_room() -> void:
	CombatRoom.encounter = CombatRoom.Encounter.WAVES
	CombatRoom.is_choosing = false
	change_scene_to_file(ROOM)
	while current_scene == null or not current_scene.is_node_ready() or current_scene == room:
		await process_frame
	room = current_scene
	player = room.player
	take_control()
	enemy().free()
	room._alive = 0
	player.global_position = CENTER
	player.max_health = FULL
	player.health = FULL


func put(name: StringName, offset: Vector2) -> Enemy:
	var foe := EnemyRoster.create(name, CENTER + offset)[0]
	foe.arena = Rect2(Vector2.ZERO, CombatRoom.SIZE)
	foe.nav = room._nav
	room._register(foe)
	player.get_parent().add_child(foe)
	return foe


## Stellt eine Wand oder Brüstung in den Raum und in die Wegfindung.
func build_wall(box: Rect2, is_low := false) -> void:
	var body := StaticBody2D.new()
	if is_low:
		body.collision_layer = Actor.LOW_OBSTACLES
	DungeonRoom.add_box(body, box)
	player.get_parent().add_child(body)
	room._nav.add_box(box)


func hit(damage := 10) -> AttackData:
	var data := AttackData.new()
	data.damage = damage
	return data


func in_phase(foe: Enemy, phase: AttackRunner.Phase) -> Callable:
	return func() -> bool: return foe.attack.phase == phase


func children(type: Variant) -> Array[Node]:
	return player.get_parent().get_children().filter(
		func(node: Node) -> bool: return is_instance_of(node, type) and not node.is_queued_for_deletion())


func foes() -> Array[Node]:
	return get_nodes_in_group("enemies").filter(
		func(foe: Enemy) -> bool: return not foe.is_dead())


## Zwischen beiden steht eine lange Wand. Wer angreift, muss einen Weg herum finden.
func test_enemy_type_all_get_around_walls() -> void:
	for name in EnemyRoster.TITLES:
		# Der Wächterstein greift nicht an, der Strahler steht fest.
		if name in [&"warden", &"beamer"]:
			continue
		await _open_room()
		build_wall(Rect2(CENTER.x + 40, CENTER.y - 90, 16, 180))
		put(name, Vector2(100, 0))
		var before := player.health
		check(await until(func() -> bool:
			player.global_position = CENTER
			player.facing = Vector2.LEFT
			return player.health < before, 1500), "%s kommt um die Wand herum" % name)


## Durch eine Wand trifft niemand, über eine Brüstung schon.
func test_enemy_type_walls_stop_hits() -> void:
	for is_low: bool in [false, true]:
		await _open_room()
		build_wall(Rect2(CENTER.x + 7, CENTER.y - 90, 8, 180), is_low)
		var foe := put(&"melee", Vector2(23, 0))
		foe.set_physics_process(false)
		player.press_attack()
		player.facing = Vector2.RIGHT
		await until(func() -> bool: return false, 40)
		check((foe.health < foe.max_health) == is_low, "Schwert %s" % ("über Brüstung" if is_low else "an Wand"))
		check(foe.can_reach(player) == is_low, "Gegner ebenso")
		check(not foe.has_clear_path(player.global_position), "beide versperren den Weg")


func test_enemy_type_wall_stops_shockwave() -> void:
	for blocked: bool in [true, false]:
		await _open_room()
		if blocked:
			build_wall(Rect2(CENTER.x + 20, CENTER.y - 90, 16, 180))
		var wave := Shockwave.new()
		wave.data = load("res://actors/stomper/stomp.tres")
		wave.target_group = &"player"
		wave.position = CENTER + Vector2(60, 0)
		player.get_parent().add_child(wave)
		var before := player.health
		await until(func() -> bool: return not is_instance_valid(wave), 300)
		check((player.health == before) == blocked, "Welle %s" % ("endet an der Wand" if blocked else "trifft"))


func test_enemy_type_jumper_lands_beside_walls() -> void:
	build_wall(Rect2(CENTER.x + 8, CENTER.y - 40, 16, 80))
	var foe := put(&"jumper", Vector2(100, 0)) as Jumper
	check(await until(func() -> bool: return foe.is_airborne(), 300), "springt über die Wand")
	check(await until(func() -> bool: return not foe.is_airborne(), 300), "landet")
	check(room._nav.is_free(foe.global_position, foe.radius - 1.5), "steht nicht in der Wand")


## Jeder kündigt seinen Angriff an und trifft jemanden, der einfach stehen bleibt.
func test_enemy_type_all_warn_then_hurt() -> void:
	for name in EnemyRoster.TITLES:
		if name == &"warden":
			continue
		await _open_room()
		var foe := put(name, Vector2(38, 0) if name == &"sleeper" else Vector2(90, 0))
		var before := player.health
		var warned := 0
		for i in 900:
			if player.health < before:
				break
			if is_instance_valid(foe) and foe.attack.phase == Phase.WINDUP:
				warned += 1
			await physics_frame
		var harm := 20 if name == &"bomber" else 10
		check(player.health == before - harm, "%s trifft, wer stehen bleibt" % name)
		check(warned >= 24, "%s warnt mindestens 0,4 s, waren %d Ticks" % [name, warned])


func test_enemy_type_charger() -> void:
	var foe := put(&"charger", Vector2(-120, 0)) as Charger
	check(await until(func() -> bool:
		return foe.attack.is_running() and foe.attack.progress() > 0.7), "zielt")
	player.global_position = CENTER + Vector2(0, 70)
	check(await until(foe.is_stunned, 200), "Wand macht benommen")
	check(player.health == FULL, "wer zur Seite geht, bleibt heil")
	check(foe.receive_hit(hit(), CENTER), "benommen verwundbar")


func test_enemy_type_jumper() -> void:
	# Die Säule liegt genau dazwischen.
	var pillar := CombatRoom.PILLARS[0]
	player.global_position = pillar + Vector2(-45, 0)
	var foe := put(&"jumper", Vector2.ZERO) as Jumper
	foe.global_position = pillar + Vector2(45, 0)
	check(await until(foe.is_airborne), "springt ab")
	var landing := foe.landing
	check(not foe.receive_hit(hit(), CENTER), "in der Luft nicht zu treffen")
	player.global_position = CENTER + Vector2(100, 0)
	await until(in_phase(foe, Phase.ACTIVE))
	check(foe.global_position.distance_to(landing) < 3.0, "landet über die Säule hinweg am Ziel")
	check(player.health == FULL, "wer die Fläche verlässt, bleibt heil")
	check(foe.receive_hit(hit(), CENTER), "am Boden verwundbar")


func test_enemy_type_jumper_stays_inside() -> void:
	var foe := put(&"jumper", Vector2(-200, 0)) as Jumper
	player.global_position = Vector2(-30, 176)
	check(await until(in_phase(foe, Phase.ACTIVE)), "springt")
	check(foe.global_position.x >= foe.radius - 1.0, "landet im Raum")


func test_enemy_type_burrower() -> void:
	var foe := put(&"burrower", Vector2(110, 0)) as Burrower
	await ticks(60)
	check(foe.is_hidden() and not foe.receive_hit(hit(), CENTER), "unter der Erde nicht zu treffen")
	check(player.living_targets().is_empty(), "Zielhilfe sucht nicht unter der Erde")
	check(await until(in_phase(foe, Phase.RECOVERY)), "taucht auf")
	check(foe.receive_hit(hit(), CENTER), "danach verwundbar")
	check(await until(foe.is_hidden, 200), "gräbt sich wieder ein")


func test_enemy_type_orbiter() -> void:
	var foe := put(&"orbiter", Vector2(72, 0)) as Orbiter
	var turned := 0.0
	var last := 0.0
	for i in 80:
		await physics_frame
		var angle := (foe.global_position - CENTER).angle()
		turned += absf(angle_difference(last, angle))
		last = angle
	check(turned > 0.7, "umkreist den Spieler, Winkel %.1f" % turned)
	check(await until(in_phase(foe, Phase.ACTIVE)), "stößt zu")
	await until(func() -> bool: return not foe.attack.is_running())
	await ticks(60)
	check(foe.global_position.distance_to(player.global_position) > 50.0, "weicht zurück")


func test_enemy_type_mortar() -> void:
	player.global_position = CombatRoom.PILLARS[0] + Vector2(-50, 0)
	var foe := put(&"mortar", Vector2.ZERO)
	foe.global_position = CombatRoom.PILLARS[0] + Vector2(50, 0)
	check(await until(func() -> bool: return children(MortarShell).size() == 1), "wirft hinter der Säule")
	foe.set_physics_process(false)
	player.global_position += Vector2(0, 60)
	check(await until(func() -> bool: return children(MortarShell).is_empty()), "schlägt ein")
	check(player.health == FULL, "wer weitergeht, bleibt heil")


func test_enemy_type_beamer() -> void:
	var foe := put(&"beamer", Vector2(100, 0)) as Beamer
	check(await until(func() -> bool: return foe.attack.phase == Phase.WINDUP and foe.attack.progress() > 0.8), "lädt")
	var at := foe.global_position
	# Läuft mit normalem Tempo im Kreis davon.
	for i in 180:
		var around := (player.global_position - foe.global_position).orthogonal().normalized()
		player.move_input = around
		await physics_frame
	check(player.health == FULL, "wer mitläuft, bleibt heil")
	check(foe.global_position.distance_to(at) < 1.0, "steht fest")
	player.move_input = Vector2.ZERO
	foe.free()
	var second := put(&"beamer", Vector2.ZERO) as Beamer
	second.global_position = CombatRoom.PILLARS[0] + Vector2(60, 0)
	player.global_position = second.global_position + Vector2(30, 0)
	check(await until(in_phase(second, Phase.WINDUP)), "lädt wieder")
	player.health = FULL
	second.attack.direction = Vector2.LEFT
	player.global_position = CombatRoom.PILLARS[0] + Vector2(-60, 0)
	await until(in_phase(second, Phase.RECOVERY))
	check(player.health == FULL, "Säule hält den Strahl auf")


## Wer im Strahl stehen bleibt, wird nach jeder Unverwundbarkeit erneut getroffen.
func check_beam_hits_again(foe: Enemy) -> void:
	check(await until(in_phase(foe, Phase.ACTIVE)), "strahlt")
	var hits: Array[int] = []
	var tick := 0
	while foe.attack.phase == Phase.ACTIVE:
		var before := player.health
		await physics_frame
		tick += 1
		if player.health < before:
			hits.append(tick)
	check(hits.size() >= 2, "derselbe Strahl trifft mehrmals: %s" % [hits])
	for i in range(1, hits.size()):
		check(hits[i] - hits[i - 1] >= roundi(player.hurt_invulnerability * 60), "nicht während der Unverwundbarkeit")


func test_enemy_type_beamer_hits_again() -> void:
	await check_beam_hits_again(put(&"beamer", Vector2(100, 0)))


func test_enemy_type_stomper() -> void:
	var foe := put(&"stomper", Vector2(80, 0))
	check(await until(func() -> bool: return children(Shockwave).size() == 1), "schickt eine Welle")
	var wave: Shockwave = children(Shockwave)[0]
	await until(func() -> bool: return wave._radius > 52.0)
	player.move_input = Vector2.RIGHT
	player.press_dodge()
	await until(func() -> bool: return children(Shockwave).is_empty())
	check(player.health == FULL, "Rolle durch die Welle hilft")
	player.move_input = Vector2.ZERO
	check(foe.max_health > 30, "zäh")


func test_enemy_type_shield_bearer() -> void:
	var foe := put(&"shield_bearer", Vector2(60, 0)) as ShieldBearer
	await until(func() -> bool: return foe.facing.x < -0.95, 200)
	var bounced := [0]
	foe.blocked.connect(func() -> void: bounced[0] += 1)
	check(not foe.receive_hit(hit(), CENTER), "von vorn geschützt")
	check(bounced[0] == 1, "meldet den Abpraller")
	var shot := Projectile.new()
	shot.data = hit()
	shot.data.projectile_speed = 200.0
	shot.target_group = &"enemies"
	shot.position = CENTER
	player.get_parent().add_child(shot)
	await ticks(40)
	check(not is_instance_valid(shot) and foe.health == foe.max_health, "Schild fängt Geschosse ab")
	check(foe.receive_hit(hit(), foe.global_position + Vector2(30, 0)), "von hinten verwundbar")
	check(await until(in_phase(foe, Phase.RECOVERY)), "stößt zu")
	check(foe.receive_hit(hit(), player.global_position), "nach dem Stoß auch von vorn")


func test_enemy_type_sleeper() -> void:
	var foe := put(&"sleeper", Vector2(120, 0)) as Sleeper
	player.facing = Vector2.RIGHT
	await ticks(90)
	check(foe.global_position.x > CENTER.x + 119.0, "steht still, wenn man hinsieht")
	check(not foe.receive_hit(hit(), CENTER), "als Statue unverwundbar")
	player.facing = Vector2.LEFT
	check(await until(foe.attack.is_running, 200), "schleicht sich an, wenn man wegsieht")
	check(foe.receive_hit(hit(), CENTER), "beim Angriff verwundbar")


func test_enemy_type_splitter() -> void:
	var foe := put(&"splitter", Vector2(100, 0))
	await ticks(5)
	foe.receive_hit(hit(999), CENTER)
	check(foes().size() == 2 and foes().all(func(half: Node) -> bool: return half is SplitterHalf),
		"zerfällt in zwei Hälften")
	var wave := room.wave
	await ticks(60)
	check(room.wave == wave, "die Welle endet nicht vor den Hälften")
	for half: Enemy in foes():
		half.receive_hit(hit(999), CENTER)
	check(await until(func() -> bool: return room.wave == wave + 1, 120), "danach geht es weiter")


## Der Schlag, der den Spalter fällt, darf die Hälften nicht gleich mitnehmen.
func test_enemy_type_splitter_real_blow() -> void:
	var foe := put(&"splitter", Vector2(28, 0))
	foe.health = 1
	player.attack_held = false
	player.press_attack()
	check(await until(foe.is_dead, 60), "Schwert fällt den Spalter")
	await until(func() -> bool: return not player.attack.is_running())
	check(foes().size() == 2, "beide Hälften überleben den Schlag")
	await ticks(30)
	check(foes().size() == 2 and player.living_targets().size() == 2, "danach sind sie Ziele")


## Dasselbe mit jeder Waffe, auch mit langen und mehrfach treffenden Schlägen.
func test_enemy_type_splitter_every_weapon() -> void:
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		await _open_room()
		player.weapon = weapon
		var foe := put(&"splitter", Vector2(28, 0))
		foe.health = 1
		await ticks(1)
		player.press_attack()
		check(await until(foe.is_dead, 120), "%s fällt den Spalter" % weapon.title)
		await until(func() -> bool: return not player.attack.is_running())
		check(foes().size() == 2, "%s: beide Hälften überleben den Schlag" % weapon.title)


func test_enemy_type_arrow_bounces_and_wakes() -> void:
	var dungeon_room := DungeonRoom.new()
	var foe := put(&"sleeper", Vector2(90, 0))
	dungeon_room._register(foe)
	foe.set_physics_process(false)
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		if weapon.attack.is_ranged():
			player.weapon = weapon
	player.facing = Vector2.RIGHT
	await ticks(1)
	player.press_attack()
	check(await until(foe.is_physics_processing, 120), "ein abgeprallter Pfeil weckt")
	check(foe.health == foe.max_health, "ohne Schaden")
	await ticks(1)
	check(children(Projectile).is_empty(), "der Pfeil bleibt an der Statue hängen")
	dungeon_room.free()


func test_enemy_type_swarm() -> void:
	var mites := EnemyRoster.create(&"swarm", CENTER)
	check(mites.size() == EnemyRoster.SWARM_SIZE, "kommt zu mehreren")
	check(mites.all(func(mite: Enemy) -> bool: return mite.max_health <= 10), "ein Treffer genügt")
	for mite in mites:
		mite.free()


func test_enemy_type_warden() -> void:
	var foe := put(&"warden", Vector2(150, 0)) as Warden
	var guard := put(&"melee", Vector2(110, 0))
	check(await until(guard.is_warded, 120), "schützt Verbündete")
	check(not guard.receive_hit(hit(), CENTER), "Geschützte sind unverwundbar")
	check(not foe.is_warded(), "schützt sich nicht selbst")
	player.global_position = foe.global_position + Vector2(-50, 0)
	guard.set_physics_process(false)
	var before := foe.global_position.distance_to(player.global_position)
	await ticks(50)
	check(foe.global_position.distance_to(player.global_position) > before + 10.0, "flieht")
	guard.set_physics_process(true)
	foe.shatter()
	await ticks(15)
	check(guard.receive_hit(hit(), CENTER), "ohne Wächterstein wieder verwundbar")


func test_enemy_type_summoner() -> void:
	var foe := put(&"summoner", Vector2(115, 0)) as Summoner
	await until(in_phase(foe, Phase.WINDUP))
	foe.receive_hit(hit(), CENTER)
	check(not foe.attack.is_running() and children(Mite).is_empty(), "ein Treffer unterbricht ihn")
	check(await until(func() -> bool: return children(Mite).size() == foe.max_minions, 1500), "ruft Splitterlinge")
	await ticks(240)
	check(children(Mite).size() <= foe.max_minions, "nie mehr als erlaubt")
	foe.receive_hit(hit(999), CENTER)
	check(foes().is_empty(), "mit ihm zerfallen alle")


func test_enemy_type_bomber() -> void:
	var foe := put(&"bomber", Vector2(40, 0)) as Bomber
	var guard := put(&"melee", Vector2(110, 0))
	guard.set_physics_process(false)
	await ticks(2)
	var from := foe.global_position
	foe.receive_hit(hit(), CENTER)
	check(foe.attack.is_running(), "ein Schlag zündet ihn")
	await until(func() -> bool: return foe.has_exploded, 120)
	check(foe.global_position.x > from.x + 15.0, "und stößt ihn weg")
	check(guard.is_dead(), "die Explosion trifft andere Gegner")
	check(player.health == FULL, "der Spieler steht weit genug weg")


func test_enemy_type_effects() -> void:
	var shot := Projectile.new()
	shot.data = hit()
	shot.data.projectile_speed = 200.0
	shot.target_group = &"player"
	shot.position = CENTER + Vector2(40, 0)
	shot.direction = Vector2.LEFT
	player.get_parent().add_child(shot)
	check(await until(func() -> bool: return children(Projectile).is_empty(), 60), "die Kugel trifft")
	check(children(Effect).size() == 1, "und zerplatzt")
	check(await until(func() -> bool: return children(Effect).is_empty(), 90), "der Effekt verschwindet")
	var shell := MortarShell.new()
	shell.data = hit()
	shell.data.reach = 26.0
	shell.target_group = &"player"
	shell.flight_time = 0.1
	shell.position = CENTER + Vector2(100, 0)
	player.get_parent().add_child(shell)
	await until(func() -> bool: return children(MortarShell).is_empty(), 60)
	check(children(Effect).size() == 1, "der Mörser explodiert")
	await until(func() -> bool: return children(Effect).is_empty(), 90)
	var foe := put(&"melee", Vector2(28, 0))
	await until(in_phase(foe, Phase.WINDUP), 200)
	check(children(Effect).is_empty(), "beim Ausholen noch kein Staub")
	await until(in_phase(foe, Phase.ACTIVE), 200)
	check(children(Effect).size() == 1, "der Schlag wirbelt Staub auf")


func test_enemy_type_picker() -> void:
	CombatRoom.single = &"warden"
	room._on_encounter_chosen(CombatRoom.Encounter.SINGLE)
	await until_reloaded(room.get_instance_id())
	check(foes().size() == 3 and foes()[0] is Warden, "gewählter Gegner erscheint mit Begleitung")
	check(room._hud.title == "Wächterstein", "Name steht in der Anzeige")


## So viele Treffer brauchte jeder auf Stufe 0, als Leben und Schaden noch einzelne
## Punkte waren. Daran ist das Kampfgefühl abgestimmt.
func test_enemy_type_hits_to_kill() -> void:
	var old_health: Dictionary[StringName, int] = {
		&"melee": 3, &"ranged": 2, &"charger": 4, &"jumper": 3, &"burrower": 3, &"orbiter": 2,
		&"mortar": 3, &"beamer": 4, &"stomper": 5, &"shield_bearer": 3, &"sleeper": 4,
		&"splitter": 3, &"swarm": 1, &"warden": 2, &"summoner": 3, &"bomber": 2,
		&"boss/colossus": 10, &"boss/colossus/bombard": 18, &"boss/colossus/geode": 12}
	check(EnemyRoster.TITLES.keys().all(func(name: StringName) -> bool: return name in old_health),
		"alle Gegner sind dabei")
	for name in old_health:
		var foe := EnemyRoster.create(name, CENTER)[0]
		_check_hits(name, foe.max_health, old_health[name])
		foe.free()
	var half := Splitter.HALF.instantiate() as Enemy
	_check_hits("Spalterhälfte", half.max_health, 1)
	half.free()
	_check_hits("Hälfte des Endbosses", SplitSkill.new().half_health, 6)


func _check_hits(name: String, health: int, old_health: int) -> void:
	var old_damage: Dictionary[String, int] = {"Schwert": 1, "Dolche": 1, "Speer": 1,
		"Kriegshammer": 3, "Sense": 2, "Bogen": 1, "Armbrust": 3}
	for weapon: WeaponData in WeaponRoster.WEAPONS.values():
		var hits := ceili(float(health) / weapon.attack.damage)
		var wanted := ceili(float(old_health) / old_damage[weapon.title])
		check(hits == wanted, "%s: %s braucht %d statt %d Treffer" % [name, weapon.title, hits, wanted])


## Je Stufe mehr Leben und mehr Schaden, ohne die gemeinsamen Vorlagen zu verändern.
func test_enemy_type_tiers_raise_health_and_damage() -> void:
	for name in EnemyRoster.TITLES:
		var before := EnemyRoster.create(name, CENTER)
		var health := before[0].max_health
		var harm := before[0].attack_data.damage if before[0].attack_data else 0
		for tier in range(1, Enemy.MAX_TIER + 1):
			for foe in EnemyRoster.create(name, CENTER, tier, tier):
				player.get_parent().add_child(foe)
				check(foe.max_health == ceili(health * (1.0 + 0.5 * tier)) and foe.health == foe.max_health,
					"%s hat auf Stufe %d mehr Leben" % [name, tier])
				if foe.attack_data:
					check(foe.attack_data.damage == (harm + 10 * tier if harm else 0),
						"%s macht auf Stufe %d mehr Schaden" % [name, tier])
				foe.free()
		for foe in before:
			foe.free()


func test_enemy_type_damage_tier_hurts_more() -> void:
	for name: StringName in [&"melee", &"ranged", &"mortar", &"stomper", &"beamer"]:
		await _open_room()
		var foe := EnemyRoster.create(name, CENTER + Vector2(70, 0), 0, 2)[0]
		foe.arena = Rect2(Vector2.ZERO, CombatRoom.SIZE)
		player.get_parent().add_child(foe)
		await until(func() -> bool: return player.health < FULL, 900)
		check(player.health == FULL - 30, "%s trifft mit 30, Leben ist %d" % [name, player.health])


## Von einem Angriff zum nächsten, gegen jemanden, der stehen bleibt.
func test_enemy_type_damage_tier_attacks_faster() -> void:
	for name: StringName in [&"melee", &"ranged", &"mortar", &"stomper"]:
		var ticks: Array[int] = []
		for tier: int in [0, 3]:
			await _open_room()
			var foe := EnemyRoster.create(name, CENTER + Vector2(85 if name != &"melee" else 25, 0), 0, tier)[0]
			foe.arena = Rect2(Vector2.ZERO, CombatRoom.SIZE)
			player.get_parent().add_child(foe)
			await until(in_phase(foe, Phase.WINDUP), 600)
			await until(in_phase(foe, Phase.NONE), 600)
			var began := Engine.get_physics_frames()
			await until(in_phase(foe, Phase.WINDUP), 600)
			await until(in_phase(foe, Phase.NONE), 600)
			ticks.append(Engine.get_physics_frames() - began)
		var ratio := float(ticks[0]) / ticks[1]
		check(ratio > 1.2 and ratio < 1.35, "%s greift auf Stufe 3 öfter an, %.2f-mal so oft" % [name, ratio])


func test_enemy_type_spawned_inherit_tiers() -> void:
	var foe := EnemyRoster.create(&"splitter", CENTER + Vector2(100, 0), 2, 3)[0]
	foe.arena = Rect2(Vector2.ZERO, CombatRoom.SIZE)
	player.get_parent().add_child(foe)
	foe.shatter()
	await physics_frame
	var halves := children(SplitterHalf)
	check(halves.size() == 2, "zwei Hälften")
	for half: Enemy in halves:
		check(half.health_tier == 2 and half.damage_tier == 3, "Hälfte erbt die Stufen")
		check(half.max_health == 18 and half.attack_data.damage == 40, "und ihre Werte")


## Sonst fehlt ein Aufsatz, wenn ein Sprite umbenannt wird.
func test_enemy_type_spikes_fit_sprites() -> void:
	for part in Spikes.PARTS:
		check(ResourceLoader.exists("res://assets/%s.png" % part), "Sprite %s gibt es" % part)
		check(Spikes.PARTS[part].size() == Enemy.MAX_TIER, "%s hat alle Stufen" % part)


func test_enemy_type_tier_buttons() -> void:
	var buttons := room.get_node("Interface/Encounters")
	check(buttons._tier_rows.size() == 3, "Stufen in allen drei Listen")
	for row: Container in buttons._tier_rows:
		check(row.get_children().filter(func(node: Node) -> bool: return node is Button).size() == 8,
			"vier Stufen für Leben, vier für Schaden")
	var row: Container = buttons._tier_rows[0]
	(row.get_child(3) as Button).pressed.emit()
	(row.get_child(9) as Button).pressed.emit()
	check(CombatRoom.health_tier == 2 and CombatRoom.damage_tier == 3, "Knöpfe stellen die Stufen ein")
	CombatRoom.encounter = CombatRoom.Encounter.SINGLE
	CombatRoom.single = &"melee"
	room.start_next_wave()
	var foe := enemy()
	check(foe.health_tier == 2 and foe.damage_tier == 3, "Gegner im Testraum bekommt sie")
	foe.free()
	CombatRoom.encounter = CombatRoom.Encounter.WAVES
	room.wave = 0
	room.start_next_wave()
	check(enemy().health_tier == 0 and enemy().damage_tier == 0, "Wellen bleiben ohne Stufen")
	CombatRoom.health_tier = 0
	CombatRoom.damage_tier = 0
