class_name PlayerState
extends RefCounted
## Paket eines Spielers: seine Figur und die Treffer, die der Host noch nicht kennt.

const SIZE := 41
const HIT_SIZE := 5
const MAX_HITS := 40


class Hit:
	var number := 0
	var enemy := 0
	var damage := 0
	## Richtung, in die der Gegner gestoßen wird.
	var angle := 0.0


## Durchlauf des Levels, zu dem die Angaben gehören.
var epoch := 0
var position := Vector2.ZERO
var facing := Vector2.RIGHT
var health := 0
var max_health := 1
var is_dodging := false
var is_hurt := false
var warp := 0
var warp_left := 0.0
var warp_color := Color.WHITE
var attack := AttackState.new()
## Nur am Boden: von 0 bis 1.
var revive_progress := 0.0
## Zählt, wie oft man geweckt wurde, und wer es zuletzt war.
var revive_count := 0
var revived_by := 0
var hits: Array[Hit] = []


func encode() -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u16(epoch)
	Packing.put_vector(out, position)
	Packing.put_angle(out, facing.angle())
	out.put_u8(health)
	out.put_u8(max_health)
	out.put_u8(int(is_dodging) | int(is_hurt) << 1)
	out.put_u8(warp)
	out.put_float(warp_left)
	out.put_u32(warp_color.to_rgba32())
	attack.encode(out)
	Packing.put_share(out, revive_progress)
	out.put_u8(revive_count % 256)
	out.put_u32(revived_by)
	var sent := hits.slice(0, MAX_HITS)
	# Die Treffer sind fortlaufend nummeriert, die erste Nummer genügt.
	out.put_u32(sent[0].number if sent else 0)
	out.put_u16(sent.size())
	for hit in sent:
		out.put_u16(hit.enemy)
		out.put_u8(hit.damage)
		Packing.put_angle(out, hit.angle)
	return out.data_array


## Null, wenn das Paket nicht passt.
static func decode(bytes: PackedByteArray) -> PlayerState:
	if bytes.size() < SIZE:
		return null
	var from := StreamPeerBuffer.new()
	from.data_array = bytes
	var state := PlayerState.new()
	state.epoch = from.get_u16()
	state.position = Packing.get_vector(from)
	state.facing = Vector2.from_angle(Packing.get_angle(from))
	state.health = from.get_u8()
	state.max_health = maxi(1, from.get_u8())
	var flags := from.get_u8()
	state.is_dodging = flags & 1
	state.is_hurt = flags & 2
	state.warp = mini(from.get_u8(), Player.Warp.size() - 1)
	state.warp_left = from.get_float()
	state.warp_color = Color.hex(from.get_u32())
	state.attack.decode(from)
	state.revive_progress = Packing.get_share(from)
	state.revive_count = from.get_u8()
	state.revived_by = from.get_u32()
	var first := from.get_u32()
	var count := from.get_u16()
	if not state.position.is_finite() or not is_finite(state.warp_left) \
			or bytes.size() != SIZE + count * HIT_SIZE:
		return null
	for i in count:
		var hit := Hit.new()
		hit.number = first + i
		hit.enemy = from.get_u16()
		hit.damage = from.get_u8()
		hit.angle = Packing.get_angle(from)
		state.hits.append(hit)
	return state
