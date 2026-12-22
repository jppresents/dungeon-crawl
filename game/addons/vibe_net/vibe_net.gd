class_name VibeNet
extends Node
## Verbindung zum Vibe-Server, für alle Spiele gleich: UDP, und wenn das nicht klappt,
## WebSocket (im Browser sofort). Verbindet von selbst neu. Alle mit gleichem App-String und
## Raum bekommen, was send() schickt; der Server kennt den Inhalt nicht.
##
##   net.start("jet-1-newyork", "default")
##   net.packet_received.connect(...)   # nur neue Pakete, alte sind schon aussortiert
##   net.send(bytes)                    # regelmäßig, immer mit vollem Zustand

## Neues Paket eines Mitspielers. [param time_ms] = Uhr des Absenders (für VibeSnapshots).
signal packet_received(sender: int, time_ms: int, payload: PackedByteArray)
## Mitspieler hat sich abgemeldet, ist verstummt, oder die Verbindung ist weg.
signal peer_left(sender: int)
signal state_changed

enum State { OFF, CONNECTING, ONLINE, WAITING }
enum Transport { NONE, UDP, WEBSOCKET }

const HELLO_CONNECTING: float = 0.5
const HELLO_ONLINE: float = 2.0
const UDP_TIMEOUT: float = 2.5
const WEBSOCKET_TIMEOUT: float = 5.0
## So lange (s) ohne jedes Paket vom Server gilt die Verbindung als verloren.
const ONLINE_TIMEOUT: float = 6.0
const RETRY_DELAY: float = 5.0
## Hängen im WebSocket mehr Bytes fest, werden Zustände ausgelassen (alte sind wertlos).
const MAX_BACKLOG: int = 16384

var udp_host: String = "127.0.0.1"
var udp_port: int = 8070
var websocket_url: String = "ws://127.0.0.1:8070"
## false = gleich WebSocket (im Browser immer).
var udp_enabled: bool = true
var debug_log: bool = true

var state: State = State.OFF
var transport: Transport = Transport.NONE
## Zufällige eigene Kennung; jedes Spiel-Ende und jeder Neustart bekommt eine neue.
var my_id: int = 0
var peers: VibePeers = VibePeers.new()

var _app: String = ""
var _room: String = ""
var _number: int = 0
var _token: PackedByteArray = PackedByteArray()
var _udp: PacketPeerUDP
var _websocket: WebSocketPeer
var _resolve_id: int = IP.RESOLVER_INVALID_ID
## Zeit (s) seit Beginn des Verbindungsversuchs bzw. seit dem letzten Paket vom Server.
var _elapsed: float = 0.0
var _hello_timer: float = 0.0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func start(app: String, room: String = "default") -> void:
	assert(VibePacket.is_valid_name(app) and VibePacket.is_valid_name(room), "VibeNet: ungültiger App- oder Raumname")
	stop()
	_app = app
	_room = room
	my_id = maxi(randi(), 1)
	_number = 0
	_connect()


func stop() -> void:
	if state == State.OFF:
		return
	if state == State.ONLINE:
		_number += 1
		_put(VibePacket.bye(my_id, _number))
		if _websocket != null:
			_websocket.poll()
	_close()
	_set_state(State.OFF)


func is_online() -> bool:
	return state == State.ONLINE


## Eigenen Zustand an alle schicken (nur, wenn verbunden). Jedes Paket bekommt die nächste Nummer.
func send(payload: PackedByteArray) -> void:
	if state != State.ONLINE:
		return
	if payload.size() + VibePacket.DATA_HEADER > VibePacket.MAX_SIZE:
		push_warning("VibeNet: Paket zu groß (%d Bytes)" % payload.size())
		return
	_number += 1
	_put(VibePacket.data(my_id, _number, Time.get_ticks_msec(), payload))


func _exit_tree() -> void:
	stop()


func _process(delta: float) -> void:
	if state == State.OFF:
		return
	_elapsed += delta
	if state == State.WAITING:
		if _elapsed >= RETRY_DELAY:
			_connect()
		return
	_poll_resolve()
	_receive()
	# _receive kann die Verbindung beendet haben.
	if state != State.CONNECTING and state != State.ONLINE:
		return
	_hello_timer -= delta
	if _hello_timer <= 0.0 and _can_send():
		_send_hello()
	_check_timeout()
	for sender: int in peers.expire(Time.get_ticks_msec()):
		peer_left.emit(sender)


func _connect() -> void:
	_close()
	_set_state(State.CONNECTING)
	if udp_enabled and not OS.has_feature("web"):
		_open_udp()
	else:
		_open_websocket()


func _open_udp() -> void:
	_elapsed = 0.0
	_hello_timer = 0.0
	transport = Transport.UDP
	if udp_host.is_valid_ip_address():
		_connect_udp(udp_host)
	else:
		# Im Hintergrund auflösen; direkt würde das Bild stehen bleiben.
		_resolve_id = IP.resolve_hostname_queue_item(udp_host, IP.TYPE_IPV4)


func _poll_resolve() -> void:
	if _resolve_id == IP.RESOLVER_INVALID_ID:
		return
	var status: IP.ResolverStatus = IP.get_resolve_item_status(_resolve_id)
	if status == IP.RESOLVER_STATUS_WAITING:
		return
	var address: String = IP.get_resolve_item_address(_resolve_id) if status == IP.RESOLVER_STATUS_DONE else ""
	IP.erase_resolve_item(_resolve_id)
	_resolve_id = IP.RESOLVER_INVALID_ID
	if not address.is_empty():
		_connect_udp(address)


func _connect_udp(address: String) -> void:
	_udp = PacketPeerUDP.new()
	if _udp.connect_to_host(address, udp_port) != OK:
		_udp = null


func _open_websocket() -> void:
	_elapsed = 0.0
	_hello_timer = 0.0
	transport = Transport.WEBSOCKET
	_websocket = WebSocketPeer.new()
	if _websocket.connect_to_url(websocket_url) != OK:
		_websocket = null


func _close() -> void:
	if _resolve_id != IP.RESOLVER_INVALID_ID:
		IP.erase_resolve_item(_resolve_id)
		_resolve_id = IP.RESOLVER_INVALID_ID
	if _udp != null:
		_udp.close()
		_udp = null
	if _websocket != null:
		_websocket.close()
		_websocket = null
	transport = Transport.NONE
	_token = PackedByteArray()
	_elapsed = 0.0
	for sender: int in peers.clear():
		peer_left.emit(sender)


func _set_state(value: State) -> void:
	if state == value:
		return
	state = value
	if debug_log:
		var via: String = "" if transport == Transport.NONE else " (%s)" % Transport.keys()[transport]
		print("[Net] %s%s %s/%s" % [State.keys()[state], via, _app, _room])
	state_changed.emit()


func _check_timeout() -> void:
	if state == State.ONLINE:
		if _elapsed > ONLINE_TIMEOUT:
			print("[Net] Verbindung verloren")
			_connect()
	elif transport == Transport.UDP:
		if _elapsed > UDP_TIMEOUT:
			print("[Net] UDP antwortet nicht, versuche WebSocket")
			_close()
			_open_websocket()
	elif _elapsed > WEBSOCKET_TIMEOUT or _websocket == null or _websocket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
		_wait()


func _wait() -> void:
	_close()
	_set_state(State.WAITING)


func _send_hello() -> void:
	_hello_timer = HELLO_ONLINE if state == State.ONLINE else HELLO_CONNECTING
	_put(VibePacket.hello(_app, _room, _token))


func _can_send() -> bool:
	if _websocket != null:
		return _websocket.get_ready_state() == WebSocketPeer.STATE_OPEN
	return _udp != null


func _put(packet: PackedByteArray) -> void:
	if not _can_send():
		return
	# Fehler egal: Pakete dürfen verloren gehen, und Ausfälle bemerkt _check_timeout.
	if _udp != null:
		_udp.put_packet(packet)
	elif _websocket.get_current_outbound_buffered_amount() < MAX_BACKLOG:
		_websocket.send(packet)


func _receive() -> void:
	if _websocket != null:
		_websocket.poll()
	var source: PacketPeer = _udp if _udp != null else _websocket
	if source == null:
		return
	while source.get_available_packet_count() > 0:
		_handle(source.get_packet())
		# Ein Paket (oder ein Signal-Empfänger) hat die Verbindung beendet.
		if source != _udp and source != _websocket:
			return


func _handle(packet: PackedByteArray) -> void:
	if packet.is_empty():
		return
	_elapsed = 0.0 if state == State.ONLINE else _elapsed
	match packet[0]:
		VibePacket.CHALLENGE:
			if packet.size() == 1 + VibePacket.TOKEN_SIZE:
				_token = packet.slice(1)
				_send_hello()
		VibePacket.WELCOME:
			if state == State.CONNECTING:
				_elapsed = 0.0
				_hello_timer = HELLO_ONLINE
				_set_state(State.ONLINE)
		VibePacket.ERROR:
			print("[Net] Server lehnt ab (Fehler %d)" % (packet[1] if packet.size() > 1 else 0))
			_wait()
		VibePacket.DATA:
			if packet.size() < VibePacket.DATA_HEADER:
				return
			var sender: int = packet.decode_u32(1)
			if sender != my_id and peers.accept(sender, packet.decode_u32(5), Time.get_ticks_msec()):
				packet_received.emit(sender, packet.decode_u32(9), packet.slice(VibePacket.DATA_HEADER))
		VibePacket.BYE:
			if packet.size() < VibePacket.BYE_SIZE:
				return
			var sender: int = packet.decode_u32(1)
			if peers.leave(sender, packet.decode_u32(5), Time.get_ticks_msec()):
				peer_left.emit(sender)
