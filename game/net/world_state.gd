class_name WorldState
extends RefCounted
## Paket des Hosts: alles, was im Level für alle gilt. Reicht aus, um den Level an
## jeder Stelle nachzubauen, zusammen mit dem Generator und dem Seed.

enum Phase { PLAYING, DEFEATED, COMPLETE }
## Zustand eines Raums als Bits.
enum Room { CLEARED = 1, FIGHTING = 2, KEY_TAKEN = 4, HEART_TAKEN = 8, VISITED = 16, UNLOCKED = 32 }

const HEADER := 13
const MEMBER_SIZE := 9
const ROOM_SIZE := 2
const ENEMY_SIZE := 21


## Ein Mitspieler. Die Reihenfolge in [member members] ist die des Beitretens.
class Member:
	var id := 0
	## Bestimmt Farbe und Startplatz.
	var slot := 0
	## Letzter Treffer dieses Spielers, den der Host verarbeitet hat.
	var last_hit := 0


class EnemyState:
	var id := 0
	var kind := 0
	var room := 0
	var position := Vector2.ZERO
	var facing := Vector2.RIGHT
	var health := 0
	var max_health := 1
	var attack := AttackState.new()


## Steigt mit jedem neuen Host. Bei zweien gilt der höhere.
var term := 0
## Ändert sich mit jedem neu aufgebauten Level.
var epoch := 0
var level_seed := 0
var phase := Phase.PLAYING
## Der Level begann mit dem Ausgang des vorigen.
var by_portal := false
var members: Array[Member] = []
## Je Raum die Bits aus [enum Room].
var rooms: Array[int] = []
var waves: Array[int] = []
var enemies: Array[EnemyState] = []


func encode() -> PackedByteArray:
	var out := StreamPeerBuffer.new()
	out.put_u16(term)
	out.put_u16(epoch)
	out.put_u32(level_seed)
	out.put_u8(phase)
	out.put_u8(int(by_portal))
	out.put_u8(members.size())
	out.put_u8(rooms.size())
	out.put_u8(enemies.size())
	for member in members:
		out.put_u32(member.id)
		out.put_u8(member.slot)
		out.put_u32(member.last_hit)
	for i in rooms.size():
		out.put_u8(rooms[i])
		out.put_u8(waves[i])
	for enemy in enemies:
		out.put_u16(enemy.id)
		out.put_u8(enemy.kind)
		out.put_u8(enemy.room)
		Packing.put_vector(out, enemy.position)
		Packing.put_angle(out, enemy.facing.angle())
		out.put_u8(enemy.health)
		out.put_u8(enemy.max_health)
		enemy.attack.encode(out)
	return out.data_array


## Null, wenn das Paket nicht passt.
static func decode(bytes: PackedByteArray) -> WorldState:
	if bytes.size() < HEADER:
		return null
	var from := StreamPeerBuffer.new()
	from.data_array = bytes
	var world := WorldState.new()
	world.term = from.get_u16()
	world.epoch = from.get_u16()
	world.level_seed = from.get_u32()
	world.phase = mini(from.get_u8(), Phase.size() - 1) as Phase
	world.by_portal = from.get_u8() != 0
	var member_count := from.get_u8()
	var room_count := from.get_u8()
	var enemy_count := from.get_u8()
	if bytes.size() != HEADER + member_count * MEMBER_SIZE + room_count * ROOM_SIZE \
			+ enemy_count * ENEMY_SIZE:
		return null
	for i in member_count:
		var member := Member.new()
		member.id = from.get_u32()
		member.slot = from.get_u8()
		member.last_hit = from.get_u32()
		world.members.append(member)
	for i in room_count:
		world.rooms.append(from.get_u8())
		world.waves.append(from.get_u8())
	for i in enemy_count:
		var enemy := EnemyState.new()
		enemy.id = from.get_u16()
		enemy.kind = from.get_u8()
		enemy.room = from.get_u8()
		enemy.position = Packing.get_vector(from)
		enemy.facing = Vector2.from_angle(Packing.get_angle(from))
		enemy.health = from.get_u8()
		enemy.max_health = maxi(1, from.get_u8())
		enemy.attack.decode(from)
		if not enemy.position.is_finite() or enemy.room >= room_count:
			return null
		world.enemies.append(enemy)
	return world


func has(room: int, bit: Room) -> bool:
	return rooms[room] & bit != 0


func member(id: int) -> Member:
	for candidate in members:
		if candidate.id == id:
			return candidate
	return null


func enemy(id: int) -> EnemyState:
	for candidate in enemies:
		if candidate.id == id:
			return candidate
	return null


## Übernimmt Schlüssel, Schlösser, Herzen und die Karte.
func apply_to(run: DungeonRun) -> void:
	run.keys.clear()
	run.opened_locks.clear()
	run.taken_hearts.clear()
	for plan in run.layout.rooms:
		if plan.key != RoomPlan.NONE and has(plan.id, Room.KEY_TAKEN):
			run.keys.append(plan.key)
		if plan.lock != RoomPlan.NONE and has(plan.id, Room.UNLOCKED):
			run.opened_locks.append(plan.lock)
		if has(plan.id, Room.HEART_TAKEN):
			run.taken_hearts.append(plan.id)
		# Eigene Besuche sind manchmal schon weiter als der Host.
		if has(plan.id, Room.VISITED) and plan.id not in run.visited:
			run.visited.append(plan.id)
