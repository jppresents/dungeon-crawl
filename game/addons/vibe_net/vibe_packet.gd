class_name VibePacket
extends RefCounted
## Paketformat des Vibe-Servers (rein, testbar). Gegenstück: vibe-server/src/protocol.js.
## Alle Zahlen little-endian. DATA: [Typ u8][Absender u32][Nummer u32][Zeit ms u32][Nutzdaten].

const VERSION: int = 1
const HELLO: int = 1
const CHALLENGE: int = 2
const WELCOME: int = 3
const DATA: int = 4
const BYE: int = 5
const ERROR: int = 6

const TOKEN_SIZE: int = 8
const DATA_HEADER: int = 13
const BYE_SIZE: int = 9
## Größtes Paket (Bytes); größere verwirft der Server.
const MAX_SIZE: int = 1200
const MAX_NAME: int = 48


## App und Raum: 1 bis 48 Zeichen aus A-Z a-z 0-9 _ . -
static func is_valid_name(text: String) -> bool:
	if text.is_empty() or text.length() > MAX_NAME:
		return false
	for i: int in text.length():
		var c: String = text[i]
		if not ((c >= "a" and c <= "z") or (c >= "A" and c <= "Z") or (c >= "0" and c <= "9") or c in "_.-"):
			return false
	return true


static func hello(app: String, room: String, token: PackedByteArray) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray([HELLO, VERSION])
	var sent_token: PackedByteArray = token.duplicate()
	sent_token.resize(TOKEN_SIZE)
	if token.size() != TOKEN_SIZE:
		sent_token.fill(0)
	packet.append_array(sent_token)
	for text: String in [app, room]:
		var bytes: PackedByteArray = text.to_ascii_buffer()
		packet.append(bytes.size())
		packet.append_array(bytes)
	return packet


static func data(sender: int, number: int, time_ms: int, payload: PackedByteArray) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(DATA_HEADER)
	packet.encode_u8(0, DATA)
	packet.encode_u32(1, sender)
	packet.encode_u32(5, number)
	packet.encode_u32(9, time_ms)
	packet.append_array(payload)
	return packet


static func bye(sender: int, number: int) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(BYE_SIZE)
	packet.encode_u8(0, BYE)
	packet.encode_u32(1, sender)
	packet.encode_u32(5, number)
	return packet
