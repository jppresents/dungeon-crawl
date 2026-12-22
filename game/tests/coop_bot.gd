extends SceneTree
## Ein ferngesteuerter Mitspieler für run_coop_tests.gd. Läuft als eigener Prozess und
## führt Befehle aus: [Nummer, Methode, Argumente] als UDP-Paket, Antwort ist das Ergebnis.

var _control := PacketPeerUDP.new()
var _results: Dictionary[int, Variant] = {}


func _initialize() -> void:
	Engine.max_fps = 60
	_control.connect_to_host("127.0.0.1", OS.get_cmdline_user_args()[0].to_int())
	_control.put_var([-1, OS.get_process_id()])
	process_frame.connect(_obey)
	change_scene_to_file("res://net/coop_lobby.tscn")


func _obey() -> void:
	while _control.get_available_packet_count() > 0:
		var command: Array = _control.get_var()
		var number: int = command[0]
		# Wiederholte Befehle nur beantworten, nicht noch einmal ausführen.
		if number not in _results:
			_results[number] = callv(command[1], command[2])
		_control.put_var([number, _results[number]])


func _dungeon() -> Dungeon:
	var dungeon := current_scene as Dungeon
	return dungeon if dungeon and dungeon.is_node_ready() else null


func look() -> Dictionary:
	var dungeon := _dungeon()
	var session := Coop.session
	if dungeon == null:
		return {"playing": false}
	var foes := {}
	for room in dungeon.rooms:
		for enemy in room.enemies():
			if not enemy.is_dead():
				foes[enemy.net_id] = [room.plan.id, enemy.health, enemy.global_position]
	var others := {}
	for player in Player.all(self):
		if player.is_remote:
			others[player.glow.to_html()] = [player.global_position, player.health, player.revive_progress, player.is_warping()]
	var fight := dungeon.fighting_room()
	return {
		"playing": true, "role": session.role, "id": session.my_id(), "epoch": session.epoch,
		"term": session.term, "seed": Dungeon.run.layout.level_seed,
		"at": dungeon.player.global_position, "health": dungeon.player.health,
		"warping": dungeon.player.is_warping(), "revive": dungeon.player.revive_progress,
		"color": dungeon.player.glow.to_html(), "room": dungeon.current.plan.id if dungeon.current else -1,
		"fight": fight.plan.id if fight else -1, "wave": fight.wave if fight else 0,
		"cleared": dungeon.rooms.filter(func(room: DungeonRoom) -> bool: return room.is_cleared) \
			.map(func(room: DungeonRoom) -> int: return room.plan.id),
		"keys": Dungeon.run.keys, "visited": Dungeon.run.visited.size(),
		"foes": foes, "others": others, "pending": session.pending_hits.size(),
		"message": dungeon._hud.message,
	}


func place(at: Vector2) -> void:
	_dungeon()._place_player(at)


func move(direction: Vector2) -> void:
	_dungeon().set_physics_process(false)
	_dungeon().player.move_input = direction


func set_health(value: int) -> void:
	_dungeon().player.max_health = maxi(5, value)
	_dungeon().player.health = value


func hurt(damage: int) -> void:
	var data := AttackData.new()
	data.damage = damage
	data.knockback = 0.0
	_dungeon().player._hurt_left = 0.0
	_dungeon().player.receive_hit(data, Vector2.ZERO)


## Trifft jeden lebenden Gegner im Raum einmal.
func strike(room: int, damage: int) -> int:
	var data := AttackData.new()
	data.damage = damage
	data.knockback = 0.0
	var struck := 0
	for enemy in _dungeon().rooms[room].enemies():
		if enemy.receive_hit(data, enemy.global_position + Vector2.LEFT):
			struck += 1
	return struck


## Ein echter Schwerthieb.
func attack() -> void:
	_dungeon().player.press_attack()


## Bild des Spiels speichern, nur mit Grafik.
func photo(path: String) -> void:
	root.get_texture().get_image().save_png(path)
