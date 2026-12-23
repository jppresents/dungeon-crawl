extends "res://tests/run_enemy_tests.gd"
## Aufruf: godot --headless --path game --fixed-fps 60 --script res://tests/run_boss_tests.gd
## Mit -- test_name läuft nur dieser Test. Prüft jede Fähigkeit für sich und jede Paarung.

const FIGHT_TICKS := 2400


func _test_prefix() -> String:
	return "test_boss_type_"


## Ein Boss, der nur diese eine Fähigkeit einsetzt.
func put_with(name: StringName, only: StringName, offset: Vector2) -> Boss:
	var boss := put(name, offset) as Boss
	boss._queue.assign([boss.skill(only)])
	return boss


func finals() -> Array[StringName]:
	var result: Array[StringName] = []
	for body in BossRoster.bodies():
		for head in BossRoster.heads_for(body):
			result.append(BossRoster.final(body, head))
	return result


func ids(boss: Boss) -> Array:
	return boss.skills.map(func(skill: BossSkill) -> StringName: return skill.id)


func test_boss_type_line_up() -> void:
	check(BossRoster.bodies().size() == 6, "sechs Zwischenbosse")
	check(finals().size() == 30, "30 Endbosse, sind %d" % finals().size())
	for name in finals():
		var parts := name.split("/")
		var small := BossRoster.create(BossRoster.mini(parts[1]))
		var large := BossRoster.create(name)
		var full := BossRoster.create(BossRoster.final(parts[1], parts[2], true))
		check(small.skills.size() == 2 and large.skills.size() == 3, "%s: zwei, dann drei" % name)
		check(ids(small).all(func(id: StringName) -> bool: return id in ids(large)), "%s: Körper bleibt" % name)
		check(full.skills.size() == (3 if parts[2] == "geode" else 4), "%s: vier" % name)
		check(large.radius > small.radius, "%s: Endboss ist größer" % name)
		for boss: Boss in [small, large, full]:
			boss.free()


## Jede Fähigkeit kündigt sich an und trifft jemanden, der einfach stehen bleibt.
func test_boss_type_skills_warn_then_hurt() -> void:
	for body in BossRoster.bodies():
		for part: BossSkill in [BossRoster.PARTS[body].body_skill, BossRoster.PARTS[body].head_skill]:
			await _open_room()
			var boss := put_with(BossRoster.mini(body), part.id, Vector2(85, 0))
			var warned := 0
			for i in 1200:
				if player.health < FULL:
					break
				if boss.is_using(part.id) and boss.attack.phase == Phase.WINDUP:
					warned += 1
				await physics_frame
			check(player.health == FULL - 10, "%s trifft, wer stehen bleibt" % part.title)
			check(warned >= 28, "%s warnt lange genug, waren %d Ticks" % [part.title, warned])


## Je Körper ein Test, damit sie parallel laufen können.
func test_boss_type_finals_colossus() -> void:
	await _check_finals(&"colossus")


func test_boss_type_finals_thunder() -> void:
	await _check_finals(&"thunder")


func test_boss_type_finals_leaper() -> void:
	await _check_finals(&"leaper")


func test_boss_type_finals_priest() -> void:
	await _check_finals(&"priest")


func test_boss_type_finals_bombard() -> void:
	await _check_finals(&"bombard")


func test_boss_type_finals_drill() -> void:
	await _check_finals(&"drill")


## Jede Paarung setzt im Kampf alles ein, was sie kann, und bleibt im Raum.
func _check_finals(body: StringName) -> void:
	for head in BossRoster.heads_for(body):
		var name := BossRoster.final(body, head)
		await _open_room()
		player.max_health = 99999
		player.health = 99999
		var boss := put(name, Vector2(150, 0)) as Boss
		var wanted := ids(boss).filter(func(id: StringName) -> bool: return id != &"split")
		var seen: Dictionary[StringName, bool] = {}
		for i in FIGHT_TICKS:
			if seen.size() == wanted.size():
				break
			if boss.current:
				seen[boss.current.id] = true
			# Weicht mal aus und bleibt mal stehen, sonst kommt kein Nahangriff heran.
			player.move_input = Vector2.from_angle(i / 90.0) * (0.5 if i % 480 < 160 else 0.0)
			if i % 200 == 0:
				for mite: Enemy in children(Mite):
					mite.shatter()
			await physics_frame
		player.move_input = Vector2.ZERO
		check(seen.size() == wanted.size(), "%s nutzt alles, war %s" % [name, seen.keys()])
		check(boss.arena.has_point(boss.global_position), "%s bleibt im Raum" % name)


## Kein Kopf schwebt, egal auf welchem Körper, in welche Richtung und bei welchem Angriff.
func test_boss_type_heads_touch_bodies() -> void:
	for name: StringName in BossRoster.bodies().map(BossRoster.mini) + finals():
		var boss := put(name, Vector2(100, 0)) as Boss
		boss.set_physics_process(false)
		var view := boss.get_node("View") as BossView
		view.set_process(false)
		var smallest := INF
		for skill: BossSkill in [null] + boss.skills.filter(func(one: BossSkill) -> bool: return one.data != null):
			boss.current = skill
			boss.attack.cancel()
			if skill:
				boss.attack.start(skill.data, Vector2.RIGHT)
			for phase: AttackRunner.Phase in [Phase.WINDUP, Phase.ACTIVE, Phase.RECOVERY] if skill else [Phase.NONE]:
				boss.attack.phase = phase
				for i in 8:
					boss.facing = Vector2.from_angle(TAU * i / 8.0)
					view._age = i * 0.4
					boss.attack._elapsed = i / 8.0 * boss.attack._duration() if skill else 0.0
					smallest = minf(smallest, _overlap(view))
		check(smallest >= 2.0, "%s: Kopf sitzt auf, Überlappung %.1f" % [name, smallest])
		boss.free()


## So weit ragt der Kopf in den Rumpf, in Maßen einer normalen Figur. Unter der Kuppel
## zählt, ob sich die Federn berühren.
func _overlap(view: BossView) -> float:
	var head_bottom := view._head().y + view._head_texture(true).get_height() / 2.0
	if view._has_springs():
		var gap := (view._neck().y - head_bottom) / BossView.COILS
		return 2.0 + (view._part_texture("leaper_coil").get_height() - gap) / view.size
	var body := view._part_texture(view.boss.body.id + "_body")
	return (head_bottom - view._torso().y + body.get_height() / 2.0) / view.size


func test_boss_type_shield() -> void:
	var boss := put_with(&"boss/leaper", &"shield", Vector2(80, 0))
	check(await until(func() -> bool: return boss.facing.x < -0.95, 200), "dreht sich um")
	check(not boss.receive_hit(hit(), CENTER), "von vorn geschützt")
	check(boss.receive_hit(hit(), boss.global_position + Vector2(40, 0)), "von hinten verwundbar")
	check(await until(in_phase(boss, Phase.RECOVERY)), "stößt zu")
	check(boss.receive_hit(hit(), player.global_position), "danach auch von vorn")


func test_boss_type_charge() -> void:
	var boss := put_with(&"boss/thunder", &"charge", Vector2(-120, 0))
	check(await until(func() -> bool: return boss.attack.is_running() and boss.attack.progress() > 0.7), "zielt")
	player.global_position = CENTER + Vector2(0, 80)
	check(await until(boss.is_stunned, 250), "Wand macht benommen")
	check(player.health == FULL, "wer zur Seite geht, bleibt heil")


func test_boss_type_beam_hits_again() -> void:
	await check_beam_hits_again(put_with(BossRoster.final(&"colossus", &"bombard", true), &"beam", Vector2(100, 0)))


func test_boss_type_jump_and_burrow() -> void:
	for pair: Array in [[&"boss/leaper", &"jump"], [&"boss/drill", &"burrow"]]:
		await _open_room()
		var boss := put_with(pair[0], pair[1], Vector2(130, 0))
		check(await until(func() -> bool: return boss.is_using(pair[1]) and boss.is_hidden()), "verschwindet")
		check(not boss.receive_hit(hit(), CENTER), "dabei nicht zu treffen")
		check(player.living_targets().is_empty(), "und kein Ziel")
		# Mit normalem Tempo, erst wenn die Stelle feststeht.
		await until(func() -> bool: return boss.attack.progress() >= 0.66)
		player.move_input = Vector2.LEFT
		await until(in_phase(boss, Phase.RECOVERY))
		player.move_input = Vector2.ZERO
		check(player.health == FULL, "%s: Weglaufen genügt" % pair[1])
		check(boss.receive_hit(hit(), CENTER), "danach verwundbar")


func test_boss_type_burst_can_be_outrun() -> void:
	var boss := put_with(&"boss/drill/colossus", &"burst", Vector2(32, 0))
	await until(in_phase(boss, Phase.WINDUP))
	await ticks(18)
	player.move_input = Vector2.LEFT
	await until(in_phase(boss, Phase.RECOVERY))
	check(player.health == FULL, "nach 0,3 s loslaufen genügt")


func test_boss_type_summon() -> void:
	var boss := put_with(&"boss/priest", &"summon", Vector2(110, 0))
	await until(in_phase(boss, Phase.WINDUP))
	boss.receive_hit(hit(), CENTER)
	check(boss.is_using(&"summon"), "ein Treffer unterbricht nicht")
	await until(in_phase(boss, Phase.RECOVERY))
	check(children(Mite).size() == 3, "ruft drei auf einmal")
	await ticks(500)
	check(children(Mite).size() == 3, "ruft erst wieder, wenn alle besiegt sind")
	for mite: Enemy in children(Mite):
		mite.shatter()
	check(await until(func() -> bool: return children(Mite).size() == 3, 700), "ruft erneut")
	boss.receive_hit(hit(999), CENTER)
	check(foes().is_empty(), "mit ihm zerfallen alle")


func test_boss_type_split() -> void:
	for body in BossRoster.bodies():
		await _open_room()
		var boss := put(BossRoster.final(body, &"geode"), Vector2(28, 0)) as Boss
		boss.health = 1
		await ticks(1)
		player.press_attack()
		await until(boss.is_dead, 60)
		if not boss.is_dead():
			# Der Schild kann den Schlag abfangen.
			boss.shatter()
		await until(func() -> bool: return not player.attack.is_running())
		var halves := foes()
		check(halves.size() == 2, "%s zerfällt in zwei, die den Schlag überleben" % body)
		for half: Boss in halves:
			check(not half.is_final and half.skills.size() == 2 and half.skill(&"split") == null,
				"%s: Zwischenboss mit allem außer Spalten" % body)
			check(half.head == boss.body, "%s: mit dem eigenen Kopf" % body)
		var wave := room.wave
		await ticks(90)
		check(player.living_targets().size() >= 1 and room.wave == wave, "%s: der Kampf geht weiter" % body)
		for half: Enemy in halves:
			half.shatter()
		check(foes().is_empty(), "%s: danach ist Schluss" % body)


## Alle Knöpfe im Testraum starten den Kampf, der daraufsteht.
func test_boss_type_buttons() -> void:
	var picker := room.get_node("Interface/Encounters")
	var minis := picker._lists[CombatRoom.Encounter.MINIBOSS].get_child(1) as Container
	check(minis.get_child_count() == 6, "ein Knopf je Zwischenboss")
	for i in 6:
		picker = room.get_node("Interface/Encounters")
		(picker._lists[CombatRoom.Encounter.MINIBOSS].get_child(1).get_child(i) as Button).pressed.emit()
		await until_reloaded(room.get_instance_id())
		var boss := enemy() as Boss
		check(boss.body.id == BossRoster.bodies()[i] and not boss.is_final, "Zwischenboss %d" % i)
	picker = room.get_node("Interface/Encounters")
	var list: Container = picker._lists[CombatRoom.Encounter.BOSS].get_child(1)
	(list.get_child(1).get_child(2) as Button).pressed.emit()
	await process_frame
	var heads := list.get_child(3)
	check((heads.get_child(2) as Button).disabled, "der eigene Kopf ist gesperrt")
	(heads.get_child(7) as Button).pressed.emit()
	await process_frame
	(list.get_child(3).get_child(0) as Button).pressed.emit()
	await until_reloaded(room.get_instance_id())
	check(ids(enemy() as Boss) == [&"shield", &"jump", &"fist", &"beam"], "Endboss mit vier Fähigkeiten")
	check(room._hud.title == "Springwächter: Schild, Sprung, Faust, Laser", "Anzeige nennt sie")
	picker = room.get_node("Interface/Encounters")
	picker._both = false


## Leben und jede Fähigkeit wachsen mit, die Vorlagen bleiben unberührt.
func test_boss_type_tiers() -> void:
	for name: StringName in [BossRoster.mini(&"thunder"), BossRoster.final(&"colossus", &"bombard", true)]:
		var plain := EnemyRoster.create(name, CENTER)[0] as Boss
		var strong := EnemyRoster.create(name, CENTER, 2, 3)[0] as Boss
		for boss: Boss in [plain, strong]:
			player.get_parent().add_child(boss)
		check(strong.max_health == plain.max_health * 2, "%s: doppeltes Leben auf Stufe 2" % name)
		for i in plain.skills.size():
			var data := plain.skills[i].data
			if data and data.damage:
				check(strong.skills[i].data.damage == data.damage + 30, "%s: %s trifft härter" % [name, plain.skills[i].id])
			if data:
				check(is_equal_approx(strong.skills[i].data.windup * 1.3, data.windup)
					and is_equal_approx(strong.skills[i].cooldown * 1.3, plain.skills[i].cooldown)
					and strong.skills[i].data.active == data.active, "%s: %s ist schneller" % [name, plain.skills[i].id])
		plain.free()
		strong.free()


func test_boss_type_halves_inherit_tiers() -> void:
	var boss := EnemyRoster.create(BossRoster.final(&"colossus", &"geode"), CENTER + Vector2(100, 0), 1, 2)[0] as Boss
	boss.arena = Rect2(Vector2.ZERO, CombatRoom.SIZE)
	player.get_parent().add_child(boss)
	boss.shatter()
	await physics_frame
	var halves := children(Boss).filter(func(one: Boss) -> bool: return not one.is_dead())
	check(halves.size() == 2, "zwei Hälften")
	for half: Boss in halves:
		check(half.max_health == 86 and half.damage_tier == 2, "Hälfte erbt die Stufen")
		check(half.skill(&"fist").data.damage == 30, "und schlägt damit zu")
