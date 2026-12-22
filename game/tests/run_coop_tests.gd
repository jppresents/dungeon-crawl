extends SceneTree
## Aufruf: godot --headless --path game --script res://tests/run_coop_tests.gd
## Mit -- test_name läuft nur dieser Test.
## Startet mehrere Spiele als eigene Prozesse und verbindet sie über einen kleinen
## Verteiler, der wie das Internet Pakete verzögert und verliert.

const Kind := RoomTemplate.Kind
const LOSS := 0.1
const DELAY_MS := 40
const HOST := Coop.Role.HOST
const GUEST := Coop.Role.GUEST

var _failures := 0
var _checks := 0
var _relay := UDPServer.new()
var _relay_port := 0
var _clients: Array[PacketPeerUDP] = []
var _queue: Array[Array] = []
var _bots: Array[Bot] = []
var _rng := RandomNumberGenerator.new()


class Bot:
	var control := UDPServer.new()
	var peer: PacketPeerUDP
	var pid := 0
	var number := 0
	var answers: Dictionary[int, Variant] = {}


func _initialize() -> void:
	Engine.max_fps = 120
	_run.call_deferred()


func _run() -> void:
	_rng.seed = 1
	_relay.listen(0, "127.0.0.1")
	_relay_port = _relay.get_local_port()
	process_frame.connect(_forward)
	var only := OS.get_cmdline_user_args()
	for method in get_method_list():
		if method.name.begins_with("test_") and (only.is_empty() or method.name in only):
			print(method.name)
			await call(method.name)
			for bot in _bots:
				OS.kill(bot.pid)
			_bots.clear()
			_clients.clear()
			_queue.clear()
	print("%d Prüfungen, %d fehlgeschlagen" % [_checks, _failures])
	quit(1 if _failures else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		printerr("  FEHLER: ", what)


# --- Verteiler ---

func _forward() -> void:
	_relay.poll()
	while _relay.is_connection_available():
		_clients.append(_relay.take_connection())
	var now := Time.get_ticks_msec()
	for client in _clients:
		while client.get_available_packet_count() > 0:
			var packet := client.get_packet()
			if packet[0] == VibePacket.HELLO:
				client.put_packet(PackedByteArray([VibePacket.WELCOME, VibePacket.VERSION]))
				continue
			for other in _clients:
				if other != client and _rng.randf() >= LOSS:
					_queue.append([now + DELAY_MS + _rng.randi_range(0, 20), other, packet])
	var waiting: Array[Array] = []
	for entry in _queue:
		if entry[0] <= now:
			entry[1].put_packet(entry[2])
		else:
			waiting.append(entry)
	_queue = waiting


# --- Mitspieler ---

func join() -> Bot:
	var bot := Bot.new()
	bot.control.listen(0, "127.0.0.1")
	var arguments: Array[String] = ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--script", "res://tests/coop_bot.gd", "--", str(bot.control.get_local_port()),
		"--server=127.0.0.1:%d" % _relay_port, "--room=test"]
	bot.pid = OS.create_process(OS.get_executable_path(), arguments)
	_bots.append(bot)
	var started := Time.get_ticks_msec()
	while bot.peer == null and Time.get_ticks_msec() - started < 20000:
		bot.control.poll()
		if bot.control.is_connection_available():
			bot.peer = bot.control.take_connection()
		await process_frame
	check(await until(bot, func(it: Dictionary) -> bool: return not it.warping, 15.0), "Mitspieler ist im Level")
	return bot


func tell(bot: Bot, method: String, arguments := []) -> Variant:
	bot.number += 1
	var number := bot.number
	for attempt in 400:
		if attempt % 40 == 0:
			bot.peer.put_var([number, method, arguments])
		await process_frame
		bot.control.poll()
		while bot.peer.get_available_packet_count() > 0:
			var answer: Array = bot.peer.get_var()
			bot.answers[answer[0]] = answer[1]
		if number in bot.answers:
			return bot.answers[number]
	return {"playing": false}


func look(bot: Bot) -> Dictionary:
	return await tell(bot, "look")


## Wartet in echter Zeit, bis [param condition] für den Mitspieler gilt.
func until(bot: Bot, condition: Callable, seconds := 4.0) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < end:
		var state := await look(bot)
		if state.playing and condition.call(state):
			return true
		await wait(0.03)
	if not condition.is_null():
		print("    zuletzt: ", await look(bot))
	return false


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func rooms_of(state: Dictionary) -> Array[RoomPlan]:
	return DungeonGenerator.generate(Dungeon.CONFIG, state.seed).rooms


func first_of(state: Dictionary, kind: Kind) -> RoomPlan:
	return rooms_of(state).filter(func(room: RoomPlan) -> bool: return room.kind == kind)[0]


## Besiegt einen Raum mit Gittern Welle für Welle.
func beat(bot: Bot, room: RoomPlan) -> void:
	for i in 60:
		if room.id in (await look(bot)).cleared:
			return
		await tell(bot, "strike", [room.id, 99])
		await wait(0.2)
	check(false, "Raum %d besiegt" % room.id)


# --- Pakete ---

func test_packets_survive_transport() -> void:
	var player := PlayerState.new()
	player.epoch = 60000
	player.position = Vector2(-1234.5, 99)
	player.health = 3
	player.revived_by = 4000000000
	player.attack.count = 255
	for i in 60:
		var hit := PlayerState.Hit.new()
		hit.number = 100 + i
		hit.enemy = 65535
		hit.damage = 2
		player.hits.append(hit)
	var bytes := player.encode()
	var copy := PlayerState.decode(bytes)
	check(copy.position == player.position and copy.epoch == 60000 and copy.revived_by == 4000000000,
		"Spieler kommt an")
	check(copy.hits.size() == PlayerState.MAX_HITS and copy.hits[5].number == 105
		and copy.hits[5].enemy == 65535, "Treffer kommen an, höchstens so viele wie erlaubt")
	check(PlayerState.decode(bytes.slice(0, -1)) == null, "gekürztes Spielerpaket wird verworfen")

	var world := WorldState.new()
	world.level_seed = 999999
	world.rooms = [WorldState.Room.CLEARED | WorldState.Room.UNLOCKED, 0]
	world.waves = [2, 0]
	for i in 16:
		var member := WorldState.Member.new()
		member.id = 4000000000 + i
		world.members.append(member)
	for i in 30:
		var enemy := WorldState.EnemyState.new()
		enemy.id = i
		enemy.room = 1
		enemy.position = Vector2(i, -i)
		world.enemies.append(enemy)
	bytes = world.encode()
	var other := WorldState.decode(bytes)
	check(bytes.size() <= Coop.MAX_WORLD_SIZE, "volle Welt passt in ein Paket")
	check(other.level_seed == 999999 and other.members[3].id == 4000000003
		and other.enemies[7].position == Vector2(7, -7) and other.rooms == world.rooms, "Welt kommt an")
	check(WorldState.decode(bytes.slice(0, -1)) == null, "gekürzte Welt wird verworfen")


# --- Zusammen spielen ---

func test_join_and_fight_together() -> void:
	var first := await join()
	var host := await look(first)
	check(host.role == HOST, "der Erste ist Host")
	await tell(first, "place", [host.at + Vector2(60, 30)])
	var second := await join()
	var guest := await look(second)
	host = await look(first)
	check(guest.role == GUEST and guest.seed == host.seed and guest.epoch == host.epoch,
		"der Zweite spielt im selben Level")
	check(guest.at.distance_to(host.at) < 40, "und erscheint neben dem Ersten")
	check(await until(first, func(it: Dictionary) -> bool: return it.others.size() == 1), "Host sieht den Gast")
	check(await until(second, func(it: Dictionary) -> bool: return it.color != host.color),
		"jeder hat seine Farbe")
	guest = await look(second)

	await tell(second, "move", [Vector2.DOWN])
	await wait(0.4)
	await tell(second, "move", [Vector2.ZERO])
	var there: Vector2 = (await look(second)).at
	check(there.distance_to(guest.at) > 20, "Gast läuft")
	check(await until(first, func(it: Dictionary) -> bool:
		return it.others[guest.color][0].distance_to(there) < 1.0), "Host sieht ihn an derselben Stelle")

	# Ein Kampf holt alle herein und zählt die Mitspieler.
	for bot: Bot in [first, second]:
		await tell(bot, "set_health", [90])
	var room := first_of(host, Kind.COMBAT)
	await tell(first, "place", [room.center])
	check(await until(second, func(it: Dictionary) -> bool:
		return it.fight == room.id and it.room == room.id and not it.warping), "Gast wird zum Kampf geholt")
	check(await until(second, func(it: Dictionary) -> bool:
		return it.foes.values().filter(func(foe: Array) -> bool: return foe[0] == room.id).size() \
			== room.waves[0].size() + 1), "ein Gegner mehr für zwei Spieler")
	host = await look(first)
	guest = await look(second)
	check(host.foes.keys() == guest.foes.keys(), "beide sehen dieselben Gegner")
	var health_of := func(state: Dictionary) -> int:
		return state.foes.values().reduce(func(sum: int, foe: Array) -> int: return sum + foe[1], 0)
	var struck: int = await tell(second, "strike", [room.id, 1])
	var left: int = health_of.call(host) - struck
	check(struck > 0 and await until(first, func(it: Dictionary) -> bool: return health_of.call(it) == left),
		"Treffer des Gastes zählen beim Host")
	await until(second, func(it: Dictionary) -> bool: return it.pending == 0)
	await wait(0.3)
	check(health_of.call(await look(first)) == left, "und zwar genau einmal")
	check(health_of.call(await look(second)) == left, "auch beim Gast")
	check(await until(second, func(it: Dictionary) -> bool: return it.health < 90, 12.0),
		"Gegner treffen auch den Gast")
	await beat(second, room)
	check(await until(first, func(it: Dictionary) -> bool: return it.fight == -1 and room.id in it.cleared),
		"Gast kann den Kampf gewinnen")

	# Schlüssel gelten für alle, eingesammelt vom Gast.
	var key_room := rooms_of(host).filter(func(it: RoomPlan) -> bool: return it.key != RoomPlan.NONE)[0] as RoomPlan
	await tell(second, "place", [key_room.center])
	if key_room.locks_in():
		await until(second, func(it: Dictionary) -> bool: return it.fight == key_room.id or key_room.id in it.cleared)
		await beat(second, key_room)
		await until(second, func(it: Dictionary) -> bool: return not it.warping)
		await tell(second, "place", [key_room.center])
	for bot: Bot in [first, second]:
		check(await until(bot, func(it: Dictionary) -> bool: return key_room.key in it.keys), "Schlüssel für alle")

	# Wer später kommt, sieht denselben Stand.
	var third := await join()
	host = await look(first)
	check(await until(third, func(it: Dictionary) -> bool:
		return it.keys == host.keys and it.cleared == host.cleared and it.others.size() == 2),
		"Später dazugekommen: gleicher Stand")

	# Boss und Ausgang: Alle landen im nächsten Level.
	var boss := first_of(host, Kind.BOSS)
	await tell(first, "place", [boss.center + Vector2(0, 60)])
	check(await until(third, func(it: Dictionary) -> bool:
		return it.fight == boss.id and it.room == boss.id and not it.warping and it.foes.size() > 0), "alle beim Boss")
	var boss_health: int = (await look(third)).foes.values().filter(
		func(foe: Array) -> bool: return foe[0] == boss.id)[0][1]
	check(boss_health == roundi(18 * (1 + 2 * DungeonRoom.BOSS_HEALTH_PER_PLAYER)), "Boss hat mehr Leben")
	await beat(first, boss)
	await wait(0.5)
	await tell(second, "place", [boss.center])
	for bot: Bot in [first, second, third]:
		check(await until(bot, func(it: Dictionary) -> bool: return it.epoch != host.epoch, 6.0), "nächster Level")
	var next := await look(first)
	for bot: Bot in [second, third]:
		check(await until(bot, func(it: Dictionary) -> bool:
			return it.seed == next.seed and it.others.size() == 2), "wieder derselbe für alle")


func test_revive_and_defeat() -> void:
	var first := await join()
	var second := await join()
	var start: Vector2 = (await look(first)).at
	await tell(first, "place", [start])
	await tell(second, "place", [start + Vector2(100, 0)])
	await tell(second, "hurt", [99])
	await wait(1.0)
	check((await look(second)).health == 0, "allein steht niemand auf")
	check((await look(second)).message == "", "der Level geht weiter")
	await tell(first, "place", [start + Vector2(80, 0)])
	var began := Time.get_ticks_msec()
	check(await until(first, func(it: Dictionary) -> bool:
		return it.others.values()[0][2] > 0.2), "Helfer sieht den Fortschritt")
	check(await until(second, func(it: Dictionary) -> bool: return it.health == 2, 5.0), "mit 2 Leben geweckt")
	var seconds := (Time.get_ticks_msec() - began) / 1000.0
	check(seconds > 2.7 and seconds < 4.0, "nach 3 Sekunden, gemessen %.1f" % seconds)
	check(await until(first, func(it: Dictionary) -> bool: return it.health == 4), "Helfer bezahlt ein Leben")
	await wait(0.4)
	check((await look(first)).health == 4, "aber nur eines")

	await tell(first, "set_health", [2])
	await tell(second, "hurt", [99])
	check(await until(second, func(it: Dictionary) -> bool: return it.health == 2, 6.0), "wieder geweckt")
	await wait(0.4)
	check((await look(first)).health == 2, "mit 2 Leben kostet es nichts")

	# Ein neuer Kampf holt auch Besiegte und weckt sie, ohne dass jemand bezahlt.
	await tell(first, "set_health", [90])
	await tell(second, "place", [start + Vector2(100, 0)])
	await tell(second, "hurt", [99])
	await until(first, func(it: Dictionary) -> bool: return it.others.values()[0][1] == 0)
	var room := first_of(await look(first), Kind.COMBAT)
	await tell(first, "place", [room.center])
	check(await until(first, func(it: Dictionary) -> bool: return it.others.values()[0][3]), "Host sieht den Teleport")
	check(await until(second, func(it: Dictionary) -> bool:
		return it.room == room.id and it.health == 2 and not it.warping), "Besiegter steht im Kampf wieder auf")
	check((await look(first)).health >= 88, "das kostet den anderen nichts")

	# Alle am Boden: gleicher Level von vorn.
	var before := await look(first)
	await tell(first, "hurt", [99])
	await tell(second, "hurt", [99])
	check(await until(second, func(it: Dictionary) -> bool: return it.message == "Besiegt"), "Gast sieht die Niederlage")
	for bot: Bot in [first, second]:
		check(await until(bot, func(it: Dictionary) -> bool:
			return it.epoch != before.epoch and it.seed == before.seed and it.health == 5, 5.0),
			"alle beginnen den Level neu")


func test_two_first_players_find_each_other() -> void:
	# Beide starten gleichzeitig und halten sich erst für den Ersten.
	join()
	await join()
	for i in 200:
		if _bots.size() == 2 and _bots.all(func(bot: Bot) -> bool: return bot.peer != null):
			break
		await wait(0.05)
	check(await until(_bots[0], func(it: Dictionary) -> bool: return it.others.size() == 1, 8.0), "sehen sich")
	check(await until(_bots[1], func(it: Dictionary) -> bool: return it.others.size() == 1, 8.0), "gegenseitig")
	var a := await look(_bots[0])
	var b := await look(_bots[1])
	check(a.seed == b.seed and a.role != b.role, "genau einer bleibt Host")


## Kampf mit drei Spielern, der Host ist [code]_bots[0][/code].
func _start_fight() -> RoomPlan:
	for i in 3:
		await tell(await join(), "set_health", [90])
	var room := first_of(await look(_bots[0]), Kind.COMBAT)
	await tell(_bots[0], "place", [room.center])
	for bot in _bots:
		check(await until(bot, func(it: Dictionary) -> bool:
			return it.fight == room.id and it.room == room.id and not it.warping), "alle im Kampf")
	return room


func _leave_suddenly(bot: Bot) -> void:
	OS.kill(bot.pid)
	_bots.erase(bot)


func test_next_player_takes_over() -> void:
	var room := await _start_fight()
	var before := await look(_bots[1])
	_leave_suddenly(_bots[0])
	check(await until(_bots[0], func(it: Dictionary) -> bool: return it.role == HOST, 6.0), "der Zweite übernimmt")
	var after := await look(_bots[0])
	check(after.epoch == before.epoch and after.seed == before.seed and after.fight == room.id,
		"mitten im selben Kampf")
	check(after.foes.keys() == before.foes.keys(), "mit denselben Gegnern")
	check(await until(_bots[1], func(it: Dictionary) -> bool:
		return it.role == GUEST and it.term == after.term and it.others.size() == 1), "der Dritte folgt ihm")
	check(after.others.size() == 1, "der alte Host ist weg")
	for bot in _bots:
		await tell(bot, "set_health", [90])
	check(await until(_bots[1], func(it: Dictionary) -> bool: return it.health < 90, 12.0), "Gegner kämpfen weiter")
	await beat(_bots[1], room)
	check(await until(_bots[0], func(it: Dictionary) -> bool: return room.id in it.cleared), "Kampf lässt sich gewinnen")

	# Auch der Letzte kann allein weitermachen, bis in den nächsten Level.
	_leave_suddenly(_bots[0])
	var last := _bots[0]
	check(await until(last, func(it: Dictionary) -> bool:
		return it.role == HOST and it.others.is_empty(), 6.0), "der Letzte übernimmt")
	var state := await look(last)
	check(room.id in state.cleared and state.epoch == before.epoch, "Fortschritt bleibt")
	var boss := first_of(state, Kind.BOSS)
	await tell(last, "place", [boss.center + Vector2(0, 60)])
	await until(last, func(it: Dictionary) -> bool: return it.fight == boss.id)
	await beat(last, boss)
	await wait(0.2)
	await tell(last, "place", [boss.center])
	check(await until(last, func(it: Dictionary) -> bool: return it.epoch != state.epoch, 6.0), "nächster Level")


func test_host_leaves_between_waves() -> void:
	var room := await _start_fight()
	check(room.waves.size() > 1, "Raum hat mehrere Wellen")
	await tell(_bots[1], "strike", [room.id, 99])
	await wait(0.2)
	_leave_suddenly(_bots[0])
	check(await until(_bots[0], func(it: Dictionary) -> bool: return it.role == HOST, 6.0), "der Zweite übernimmt")
	check(await until(_bots[1], func(it: Dictionary) -> bool:
		return it.wave == 2 and it.foes.values().any(func(foe: Array) -> bool: return foe[0] == room.id)),
		"nächste Welle kommt")


## Wie ein Handy, auf dem kurz eine andere App offen war.
func test_sleeping_host_returns_as_guest() -> void:
	var room := await _start_fight()
	var sleeper := _bots[0]
	OS.execute("kill", ["-STOP", str(sleeper.pid)])
	check(await until(_bots[1], func(it: Dictionary) -> bool: return it.role == HOST, 6.0), "der Zweite übernimmt")
	await beat(_bots[1], room)
	OS.execute("kill", ["-CONT", str(sleeper.pid)])
	var host := await look(_bots[1])
	check(await until(sleeper, func(it: Dictionary) -> bool:
		return it.role == GUEST and it.cleared == host.cleared and it.others.size() == 2, 12.0),
		"der alte Host kehrt als Gast zum neuen Stand zurück")
	check((await look(_bots[1])).role == HOST, "der neue bleibt Host")
	check(await until(_bots[1], func(it: Dictionary) -> bool: return it.others.size() == 2), "alle wieder da")
