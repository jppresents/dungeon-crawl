extends SceneTree
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_special_tests.gd
## Mit -- test_name läuft nur ein Test. Prüft das Aufladen und jede Spezialfähigkeit.

const ROOM := "res://levels/combat_room.tscn"
const START := Vector2(290, 176)

var _failures := 0
var _checks := 0
var room: CombatRoom
var player: Player


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var wanted := OS.get_cmdline_user_args()
	for method in get_method_list():
		if not method.name.begins_with("test_") or wanted and method.name not in wanted:
			continue
		CombatRoom.is_choosing = false
		change_scene_to_file(ROOM)
		while current_scene == null or not current_scene.is_node_ready() or current_scene == room:
			await process_frame
		room = current_scene
		player = room.player
		room.set_physics_process(false)
		(get_first_node_in_group("enemies") as Enemy).free()
		player.global_position = START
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


func until(condition: Callable, limit := 600) -> bool:
	for i in limit:
		if condition.call():
			return true
		await physics_frame
	return false


## Ein Gegner mit viel Leben, der sich nicht von selbst bewegt.
func foe_at(offset: Vector2, acts := false) -> Enemy:
	var foe: Enemy = preload("res://actors/melee/melee_enemy.tscn").instantiate()
	foe.max_health = 900
	foe.spawn_delay = 99.0
	foe.position = START + offset
	player.add_sibling(foe)
	if not acts:
		foe.set_physics_process(false)
	return foe


func lost(foe: Enemy) -> int:
	return foe.max_health - foe.health


## Lädt die Waffe bis zu dieser Stufe und löst aus. Wartet, bis alles vorbei ist.
func use(weapon: StringName, stage: int, wait := true) -> void:
	player.weapon = WeaponRoster.weapons[weapon]
	player.gain_power(player.weapon.special.power_needed[stage - 1])
	check(player.special_stage() == stage, "%s: Stufe %d geladen" % [weapon, stage])
	player.press_special()
	await ticks(2)
	check(player.special != null and player.power == 0, "%s: ausgelöst, Leiste leer" % weapon)
	if wait:
		check(await until(func() -> bool: return player.special == null, 300), "%s: geht zu Ende" % weapon)


func nodes(type: String) -> Array[Node]:
	return room.find_children("*", type, true, false)


func test_every_weapon_has_a_special() -> void:
	for weapon: WeaponData in WeaponRoster.weapons.values():
		check(weapon.special.power_needed.size() == 2, "%s: zwei Stufen" % weapon.title)
	var daggers := WeaponRoster.weapons[&"daggers"]
	check(Special.power_per_hit(daggers.attack) * 6 == daggers.special.power_needed[0]
		and Special.power_per_hit(daggers.attack) * 12 == daggers.special.power_needed[1],
		"sechs Dolchtreffer je Stufe")


## Wie viel Power bringt Dauerangriff auf einen Gegner je Sekunde?
func test_all_weapons_charge_equally_fast() -> void:
	var rates := {}
	for id in WeaponRoster.weapons:
		player.weapon = WeaponRoster.weapons[id]
		player.global_position = START
		var foe := foe_at(Vector2(22, 0))
		var hits: Array[int] = []
		var tick := [0]
		var note := func(_target: Actor) -> void: hits.append(tick[0])
		player.landed_hit.connect(note)
		player.attack_held = true
		while hits.size() < 5 and tick[0] < 900:
			player.global_position = START
			tick[0] += 1
			# Bilder statt Ticks, damit die Trefferpause mitzählt.
			await process_frame
		player.attack_held = false
		player.landed_hit.disconnect(note)
		await until(func() -> bool: return not player.attack.is_running())
		foe.free()
		var seconds := (hits[4] - hits[0]) / 60.0
		rates[id] = 4 * Special.power_per_hit(player.weapon.attack) / seconds
	print("  Power je Sekunde: ", rates)
	for id: StringName in rates:
		check(absf(rates[id] / rates[&"daggers"] - 1.0) < 0.05, "%s lädt so schnell wie die Dolche" % id)


func test_damage_charges() -> void:
	var foe := foe_at(Vector2(28, 0))
	player.press_attack()
	await until(func() -> bool: return lost(foe) > 0)
	check(player.power == 15, "ausgeteilter Schaden lädt")
	player.receive_hit(AttackData.new(), START)
	check(player.power == 25, "erlittener Schaden lädt")
	player.receive_hit(AttackData.new(), START)
	check(player.power == 25, "ein Treffer ohne Schaden lädt nicht")
	player.gain_power(9999)
	check(player.power == player.weapon.special.max_power(), "mehr als voll geht nicht")
	player.weapon = WeaponRoster.weapons[&"spear"]
	check(player.power == 0, "eine andere Waffe beginnt leer")


func test_weapon_level_changes_damage_but_not_charge() -> void:
	player.apply_progress(Progress.everything_unlocked())
	var foe := foe_at(Vector2(28, 0))
	player.press_attack()
	await until(func() -> bool: return lost(foe) > 0)
	check(lost(foe) > 10 and player.power == 15, "Waffenlevel lädt nicht schneller")
	await until(func() -> bool: return not player.attack.is_running())
	foe.health = foe.max_health
	await use(&"scythe", 1)
	check(lost(foe) > 15, "Waffenlevel zählt für die Fähigkeit")


func test_needs_power_and_empties_bar() -> void:
	player.press_special()
	await ticks(3)
	check(player.special == null, "ungeladen passiert nichts")
	player.gain_power(player.weapon.special.power_needed[1] - 1)
	check(player.special_stage() == 1, "kurz vor Stufe 2 ist Stufe 1 bereit")
	player.press_special()
	await ticks(2)
	check(player.special and player.special.stage == 1 and player.power == 0, "alles wird verbraucht")


func test_special_does_not_charge_itself() -> void:
	foe_at(Vector2(30, 0))
	for id in WeaponRoster.weapons:
		for stage: int in [1, 2]:
			player.global_position = START
			await use(id, stage)
			await ticks(90)
			check(player.power == 0, "%s Stufe %d lädt sich nicht selbst" % [id, stage])


func test_special_cancels_reload() -> void:
	player.weapon = WeaponRoster.weapons[&"crossbow"]
	player.gain_power(150)
	player.press_attack()
	await until(func() -> bool: return player.attack.phase == AttackRunner.Phase.RECOVERY)
	player.press_special()
	await ticks(2)
	check(player.special != null, "bricht das Nachladen ab")


func test_dodge_cancels_windup() -> void:
	await use(&"scythe", 2, false)
	player.press_dodge()
	await ticks(2)
	check(player.is_dodging() and player.special == null, "Rolle bricht das Ausholen ab")


func test_hit_does_not_cancel() -> void:
	await use(&"sword", 2, false)
	player.receive_hit(AttackData.new(), START)
	await ticks(2)
	check(player.special != null and player.attack.is_running(), "ein Treffer unterbricht nicht")


func test_sword() -> void:
	var near := foe_at(Vector2(60, 0))
	var far := foe_at(Vector2(110, 0))
	await use(&"sword", 1)
	await ticks(50)
	check(lost(near) == 20 and lost(far) == 20, "Klingenwelle trifft hintereinander je einmal")
	check(nodes("BladeWave").is_empty(), "Klingenwelle verschwindet")
	near.health = near.max_health
	near.position = START + Vector2(84, 0)
	far.free()
	await use(&"sword", 2)
	check(lost(near) == 60, "Riesenklinge trifft dreimal, Schaden %d" % lost(near))


func test_wave_stops_at_wall() -> void:
	player.global_position = CombatRoom.PILLARS[0] + Vector2(-60, 0)
	var foe := foe_at(Vector2.ZERO)
	foe.global_position = CombatRoom.PILLARS[0] + Vector2(50, 0)
	player.facing = Vector2.RIGHT
	await use(&"sword", 1)
	await ticks(50)
	check(lost(foe) == 0, "Säule hält die Klingenwelle auf")


func test_daggers() -> void:
	var foe := foe_at(Vector2(50, 0))
	player.move_input = Vector2.RIGHT
	await use(&"daggers", 1, false)
	check(player.is_invulnerable(), "Schattenschritt ist unverwundbar")
	await until(func() -> bool: return player.special == null)
	check(lost(foe) == 20 and player.global_position.x > foe.global_position.x, "geht durch und trifft")
	player.move_input = Vector2.ZERO
	player.global_position = START
	var others: Array[Enemy] = [foe, foe_at(Vector2(0, 70)), foe_at(Vector2(60, 70))]
	foe.health = foe.max_health
	await use(&"daggers", 2)
	var total := 0
	for one in others:
		total += lost(one)
		check(lost(one) > 0, "Schattentanz besucht jeden")
	check(total == 120, "sechs Treffer, Schaden %d" % total)


func test_dance_needs_target_and_avoids_walls() -> void:
	player.weapon = WeaponRoster.weapons[&"daggers"]
	player.gain_power(999)
	player.press_special()
	await ticks(5)
	check(player.special == null and player.special_stage() == 2, "ohne Gegner bleibt die Power")
	var foe := foe_at(Vector2.ZERO)
	foe.global_position = Vector2(CombatRoom.SIZE.x - 9, 176)
	player.global_position = foe.global_position - Vector2(60, 0)
	await use(&"daggers", 2, false)
	var inside := true
	while player.special:
		inside = inside and player.fits_at(player.global_position)
		await physics_frame
	check(inside and lost(foe) == 120, "landet nie in der Wand, Schaden %d" % lost(foe))


func test_spear_charge() -> void:
	var foe := foe_at(Vector2(60, 0), true)
	await use(&"spear", 1)
	check(lost(foe) == 15 and foe.global_position.x > START.x + 150, "schiebt den Gegner mit")
	check(foe.is_stunned(), "Mitgeschobene sind benommen")
	foe.free()
	var second := foe_at(Vector2.ZERO, true)
	second.global_position = Vector2(500, 176)
	player.global_position = Vector2(420, 176)
	await use(&"spear", 1)
	check(lost(second) == 45, "an der Wand gibt es Extraschaden, Schaden %d" % lost(second))
	check(second.global_position.x < CombatRoom.SIZE.x - 5, "niemand landet in der Wand")


func test_spear_rain() -> void:
	var foe := foe_at(Vector2(90, 0))
	var outside := foe_at(Vector2(-60, 0))
	player.move_input = Vector2(0.01, 0)
	await use(&"spear", 2)
	await ticks(120)
	check(lost(foe) >= 30, "mehrere Speere treffen, Schaden %d" % lost(foe))
	check(lost(outside) == 0, "daneben passiert nichts")
	check(nodes("SpearRain").is_empty(), "der Regen hört auf")


func test_hammer_throw() -> void:
	var near := foe_at(Vector2(50, 0))
	var far := foe_at(Vector2(100, 0))
	var beyond := foe_at(Vector2(150, 0))
	await use(&"hammer", 1, false)
	check(await until(player.is_weapon_away, 60), "Hammer fliegt")
	player.press_attack()
	await ticks(3)
	check(not player.attack.is_running() or player.attack.data != player.attack_data, "ohne Hammer kein Angriff")
	check(await until(func() -> bool: return player.special == null, 200), "Hammer kommt zurück")
	check(lost(near) == 40 and lost(far) == 40, "jeder bekommt einmal Schaden")
	check(lost(beyond) == 0, "fliegt höchstens drei Hammerlängen")


func test_hammer_returns_at_wall() -> void:
	player.global_position = Vector2(CombatRoom.SIZE.x - 40, 176)
	player.facing = Vector2.RIGHT
	await use(&"hammer", 1, false)
	await until(player.is_weapon_away, 60)
	check(await until(func() -> bool: return player.special == null, 20), "kommt an der Wand sofort zurück")


func test_hammer_spiral() -> void:
	var foes: Array[Enemy] = []
	for i in 6:
		foes.append(foe_at(Vector2.from_angle(i * TAU / 6.0) * (30.0 + i * 15.0)))
	await use(&"hammer", 2, false)
	await until(player.is_weapon_away, 60)
	var farthest := 0.0
	var inside := true
	while player.special:
		for hammer: Node2D in nodes("ThrownHammer"):
			farthest = maxf(farthest, hammer.global_position.distance_to(player.global_position))
			inside = inside and Rect2(Vector2.ZERO, CombatRoom.SIZE).has_point(hammer.global_position)
		await physics_frame
	check(absf(farthest - 3.0 * HammerSpecial.LENGTH) < 6.0, "Spirale ist 6 Hammerlängen groß, war %d" % farthest)
	check(inside, "bleibt im Raum")
	for foe in foes:
		check(lost(foe) == 60, "jeder in der Spirale wird einmal getroffen, Schaden %d" % lost(foe))


func test_scythe() -> void:
	var foe := foe_at(Vector2(100, 0), true)
	await use(&"scythe", 1)
	await ticks(30)
	check(lost(foe) == 15, "Ernte trifft weit weg")
	check(foe.global_position.distance_to(player.global_position) < 40.0, "und zieht heran")
	foe.global_position = START + Vector2(70, 0)
	foe_at(Vector2(-70, 0))
	player.health = 20
	await use(&"scythe", 2)
	await ticks(60)
	check(player.health == 28, "Seelenernte heilt je Treffer, Leben %d" % player.health)
	check(nodes("Soul").is_empty(), "Seelen kommen an")


func test_bow() -> void:
	player.move_input = Vector2.ZERO
	await use(&"bow", 1, false)
	await until(func() -> bool: return nodes("Projectile").size() > 0, 60)
	var ways := nodes("Projectile").map(func(arrow: Projectile) -> float: return arrow.direction.angle())
	check(ways.size() == 4 and ways.max() > ways.min(), "vier Pfeile streuen")
	await until(func() -> bool: return nodes("Projectile").is_empty() and player.special == null)
	var foes: Array[Enemy] = []
	for i in 4:
		foes.append(foe_at(Vector2.from_angle(i * TAU / 4.0) * 70.0))
	var all: Array[Projectile] = []
	var facings := {}
	await use(&"bow", 2, false)
	while player.special:
		for arrow: Projectile in nodes("Projectile"):
			if arrow not in all:
				all.append(arrow)
		facings[roundi(player.facing.angle() * 10)] = true
		await physics_frame
		all.assign(all.filter(func(arrow: Variant) -> bool: return is_instance_valid(arrow)))
	check(facings.size() >= 8, "dreht sich im Kreis")
	await ticks(40)
	for foe in foes:
		check(lost(foe) >= 10, "Pfeile in jede Richtung")


func test_bow_circle_count() -> void:
	var count := [0]
	node_added.connect(func(node: Node) -> void:
		if node is Projectile:
			count[0] += 1)
	await use(&"bow", 2)
	check(count[0] == 16, "16 Pfeile, waren %d" % count[0])


func test_crossbow() -> void:
	var hit := foe_at(Vector2(80, 0))
	var beside := foe_at(Vector2(85, 30))
	await use(&"crossbow", 1)
	await ticks(20)
	check(lost(hit) == 50 and lost(beside) == 35, "Explosion trifft auch daneben")
	beside.free()
	hit.health = hit.max_health
	await use(&"crossbow", 2)
	check(await until(func() -> bool: return nodes("RicochetBolt").is_empty(), 900), "Querschläger endet")
	check(lost(hit) >= 60, "trifft nach dem Abprallen noch einmal, Schaden %d" % lost(hit))


func test_boss_is_not_moved() -> void:
	for id: StringName in [&"spear", &"scythe"]:
		var boss := EnemyRoster.create(&"boss/colossus", START + Vector2(70, 0), 0, 0)[0]
		player.add_sibling(boss)
		boss.set_physics_process(false)
		boss._forming_left = 0.0
		player.global_position = START
		await use(id, 1)
		check(boss.health < boss.max_health and boss.knockback.length() < 1.0
			and boss.global_position.distance_to(START + Vector2(70, 0)) < 2.0, "%s: Boss bleibt stehen" % id)
		boss.free()


func test_button() -> void:
	room.set_physics_process(true)
	var controls := room._controls
	await ticks(2)
	check(controls.special_stage == 0, "Knopf beginnt leer")
	controls._press(1, controls.special_center())
	check(controls.is_attack_held(), "ungeladen ist dort Angriff")
	controls._release(1)
	await until(func() -> bool: return not player.attack.is_running())
	player.gain_power(90)
	await ticks(2)
	check(controls.special_stage == 1 and is_equal_approx(controls.special_progress, 0.5), "Knopf zeigt Stufe und Rest")
	controls._press(1, controls.special_center())
	await ticks(2)
	check(player.special != null and not controls.is_attack_held(), "Knopf löst aus")
	await until(func() -> bool: return player.special == null)
	player.gain_power(80)
	Input.action_press("special")
	var event := InputEventAction.new()
	event.action = "special"
	event.pressed = true
	Input.parse_input_event(event)
	check(await until(func() -> bool: return player.special != null, 10), "Taste löst aus")
	Input.action_release("special")


func test_death_ends_special() -> void:
	await use(&"hammer", 2, false)
	await until(player.is_weapon_away, 60)
	player.health = 1
	player.receive_hit(AttackData.new(), START)
	await ticks(3)
	check(player.is_dead() and player.special == null and nodes("ThrownHammer").is_empty(), "Tod beendet alles")
