class_name Coop
extends Node
## Gemeinsame Sitzung über den Vibe-Server. Überlebt Levelwechsel und kennt nur
## Pakete und Rollen, keine Figuren. Regeln und Aufbau: docs/multiplayer.md

enum Role { SEARCHING, HOST, GUEST }

## Zählt mit jedem geänderten Paketformat hoch, damit alte Versionen unter sich bleiben.
const APP := "dungeon-1"
const ROOM := "default"
const SERVER := "jppresents.net"
const WEBSOCKET := "wss://jppresents.net/vibe"
const PORT := 8070

const SEND_INTERVAL := 0.05
## So lange hört man nach einem Host, bevor man selbst einer wird.
const SEARCH_TIME := 1.5
## Nach so langer Stille gilt jemand als weg. Beim Levelwechsel ist es im Browser auch
## einmal länger als eine Sekunde still.
const PEER_TIMEOUT_MS := 3500
## Ist der Host weg, wartet der Nächste kurz, jeder weitere länger. So übernimmt nur einer.
const TAKE_OVER_WAIT := 0.3
const TAKE_OVER_STEP := 1.0
## Verzögerung, mit der andere Figuren gezeigt werden, damit sie nicht ruckeln.
const DELAY_MS := 100.0
const MAX_WORLD_SIZE := VibePacket.MAX_SIZE - VibePacket.DATA_HEADER - 1

enum Packet { PLAYER, WORLD }

## Leer im Einzelspiel.
static var session: Coop

var net := VibeNet.new()
var role := Role.SEARCHING
var host_id := 0
var term := 0
var epoch := 0
## Neu dabei: erscheint neben einem Mitspieler statt am Start.
var just_joined := false

## Neuester Stand des Hosts, nur bei Gästen. Dazu die Stände davor zum Glätten.
var world: WorldState
var world_history := _history()
## Neuester Stand je Mitspieler und die davor.
var players: Dictionary[int, PlayerState] = {}
var player_history: Dictionary[int, VibeSnapshots] = {}

## Reihenfolge des Beitretens. Führt der Host, Gäste übernehmen sie von ihm.
var members: Array[WorldState.Member] = []
## Beim Host: gemeldete Treffer, die noch auszuführen sind.
var incoming_hits: Array[PlayerState.Hit] = []
## Beim Gast: eigene Treffer, die der Host noch nicht bestätigt hat.
var pending_hits: Array[PlayerState.Hit] = []

var _hit_number := 0
var _searched := 0.0
## Beim Suchen war die eigene Verbindung weg, der Host ist also vielleicht noch da.
var _was_offline := false


static func is_guest() -> bool:
	return session != null and session.role != Role.HOST


## Zusatzangaben beim Start, am Desktop als --name=wert, im Browser als ?name=wert.
static func option(option_name: String, fallback: String) -> String:
	if OS.has_feature("web"):
		var value := str(JavaScriptBridge.eval(
			"new URLSearchParams(location.search).get('%s') || ''" % option_name, true))
		return value if value else fallback
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % option_name):
			return argument.get_slice("=", 1)
	return fallback


func _ready() -> void:
	# Die anderen spielen weiter, auch wenn hier etwas pausiert.
	process_mode = Node.PROCESS_MODE_ALWAYS
	net.peers.timeout_ms = PEER_TIMEOUT_MS
	net.udp_host = SERVER
	net.udp_port = PORT
	net.websocket_url = WEBSOCKET
	var local := option("server", "")
	if local and not OS.has_feature("web"):
		net.udp_host = local.get_slice(":", 0)
		if ":" in local:
			net.udp_port = local.get_slice(":", 1).to_int()
		net.websocket_url = "ws://%s:%d" % [net.udp_host, net.udp_port]
	net.packet_received.connect(_on_packet)
	net.peer_left.connect(_on_peer_left)
	add_child(net)


func connect_to_server() -> void:
	var room := option("room", ROOM)
	net.start(APP, room if VibePacket.is_valid_name(room) else ROOM)


func my_id() -> int:
	return net.my_id


func is_host() -> bool:
	return role == Role.HOST


## Eigener Platz, bestimmt die Farbe. 0, solange der Host einen noch nicht kennt.
func slot_of(id: int) -> int:
	for member in members:
		if member.id == id:
			return member.slot
	return 0


func search() -> void:
	role = Role.SEARCHING
	host_id = 0
	world = null
	world_history = _history()
	pending_hits.clear()
	_searched = 0.0
	_was_offline = false


func become_host() -> void:
	role = Role.HOST
	host_id = my_id()
	term += 1
	world = null
	incoming_hits.clear()
	pending_hits.clear()


## Ist dieser Spieler an der Reihe, weil sich kein Host mehr meldet?
func may_take_over() -> bool:
	if role != Role.SEARCHING:
		return false
	var turn := 0
	for member in members:
		if member.id == my_id():
			break
		if member.id in players:
			turn += 1
	var wait := SEARCH_TIME if _was_offline else TAKE_OVER_WAIT
	return _searched >= wait + turn * TAKE_OVER_STEP


## Führt den laufenden Level als Host weiter.
func take_over() -> void:
	become_host()
	members = members.filter(func(member: WorldState.Member) -> bool:
		return member.id == my_id() or member.id in players)
	_add_member(my_id())


## Beginnt eine neue Sitzung mit einem eigenen Level.
func found() -> void:
	become_host()
	members.clear()
	_add_member(my_id())
	# Zufällig, damit niemand den Level einer früheren Sitzung für diesen hält.
	epoch = randi_range(1, 60000)
	just_joined = false


func next_epoch() -> void:
	epoch = epoch % 65535 + 1
	incoming_hits.clear()


## Als Gast: der Level des Hosts ist geladen.
func enter_epoch(new_epoch: int) -> void:
	epoch = new_epoch
	pending_hits.clear()


func report_hit(enemy: int, damage: int, angle: float) -> void:
	_hit_number += 1
	var hit := PlayerState.Hit.new()
	hit.number = _hit_number
	hit.enemy = enemy
	hit.damage = damage
	hit.angle = angle
	pending_hits.append(hit)


## Schaden, den der Host noch nicht eingerechnet hat.
func pending_damage(enemy: int) -> int:
	var damage := 0
	for hit in pending_hits:
		if hit.enemy == enemy:
			damage += hit.damage
	return damage


func send_player(state: PlayerState) -> void:
	state.epoch = epoch
	state.hits = pending_hits
	_send(Packet.PLAYER, state.encode())


func send_world(state: WorldState) -> void:
	state.term = term
	state.epoch = epoch
	state.members = members
	var bytes := state.encode()
	if bytes.size() > MAX_WORLD_SIZE:
		push_error("Weltpaket zu groß: %d Bytes" % bytes.size())
		return
	_send(Packet.WORLD, bytes)


func _send(kind: Packet, bytes: PackedByteArray) -> void:
	var packet := PackedByteArray([kind])
	packet.append_array(bytes)
	net.send(packet)


func _process(delta: float) -> void:
	if role != Role.SEARCHING:
		return
	if net.is_online():
		_searched += delta
	else:
		_searched = 0.0
		_was_offline = true


## Es meldet sich kein Host.
func found_nobody() -> bool:
	return role == Role.SEARCHING and _searched >= SEARCH_TIME


func _on_packet(sender: int, time_ms: int, payload: PackedByteArray) -> void:
	if payload.is_empty():
		return
	var bytes := payload.slice(1)
	match payload[0]:
		Packet.PLAYER:
			var state := PlayerState.decode(bytes)
			if state:
				_on_player(sender, time_ms, state)
		Packet.WORLD:
			var state := WorldState.decode(bytes)
			if state:
				_on_world(sender, time_ms, state)


func _on_player(sender: int, time_ms: int, state: PlayerState) -> void:
	var old: PlayerState = players.get(sender)
	if old == null or old.epoch != state.epoch:
		player_history[sender] = _history()
	players[sender] = state
	player_history[sender].add(time_ms, Time.get_ticks_msec(), state)
	if is_host():
		_take_hits(sender, state)


func _take_hits(sender: int, state: PlayerState) -> void:
	var member := _add_member(sender)
	for hit in state.hits:
		if hit.number > member.last_hit:
			member.last_hit = hit.number
			if state.epoch == epoch:
				incoming_hits.append(hit)


func _on_world(sender: int, time_ms: int, state: WorldState) -> void:
	if role == Role.HOST:
		if not _outranks_me(sender, state):
			return
		# Zwei Hosts: gleichzeitig gestartet, oder dieses Gerät hat geschlafen.
		just_joined = true
		search()
	if role == Role.SEARCHING:
		role = Role.GUEST
	elif sender != host_id and state.term <= term:
		return
	if sender != host_id:
		host_id = sender
		world_history = _history()
	elif world and world.epoch != state.epoch:
		world_history = _history()
	term = state.term
	world = state
	members = state.members
	world_history.add(time_ms, Time.get_ticks_msec(), state)
	var me := state.member(my_id())
	if me:
		pending_hits = pending_hits.filter(
			func(hit: PlayerState.Hit) -> bool: return hit.number > me.last_hit)


## Beide Seiten müssen hier zum selben Ergebnis kommen.
func _outranks_me(other: int, state: WorldState) -> bool:
	if state.term != term:
		return state.term > term
	if state.members.size() != members.size():
		return state.members.size() > members.size()
	return other < my_id()


func _add_member(id: int) -> WorldState.Member:
	for member in members:
		if member.id == id:
			return member
	var added := WorldState.Member.new()
	added.id = id
	while members.any(func(member: WorldState.Member) -> bool: return member.slot == added.slot):
		added.slot += 1
	members.append(added)
	return added


func _on_peer_left(id: int) -> void:
	players.erase(id)
	player_history.erase(id)
	if is_host():
		members = members.filter(
			func(member: WorldState.Member) -> bool: return member.id != id)
	elif id == host_id:
		search()


static func _history() -> VibeSnapshots:
	var result := VibeSnapshots.new()
	result.delay_ms = DELAY_MS
	return result
