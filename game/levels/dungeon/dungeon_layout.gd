class_name DungeonLayout
extends RefCounted
## Fertiger Bauplan eines Levels. Reine Daten, ohne Szenen.

const WALL := 24.0
const DOOR_WIDTH := 48.0
## Abstand zwischen den Räumen benachbarter Spalten und Zeilen.
const GAP := 72.0

var level_seed := 0
## Zählt ab 1.
var tier := 1
var rooms: Array[RoomPlan] = []


func first_of(kind: RoomTemplate.Kind) -> RoomPlan:
	for room in rooms:
		if room.kind == kind:
			return room
	return null


func neighbours(room: RoomPlan) -> Array[RoomPlan]:
	return rooms.filter(func(other: RoomPlan) -> bool:
		return other.parent == room.id or room.parent == other.id)


## Richtung der Tür von [param from] zu [param to].
static func direction(from: RoomPlan, to: RoomPlan) -> Vector2:
	return Vector2(to.cell - from.cell)


## Mitte der Türöffnung in der Wand von [param from].
static func doorway(from: RoomPlan, to: RoomPlan) -> Vector2:
	var dir := direction(from, to)
	return from.center + dir * (from.template.size / 2.0 + Vector2(WALL, WALL) / 2.0)


## Begehbare Fläche zwischen einem Raum und seinem Elternraum, samt Türöffnungen.
func corridor(room: RoomPlan) -> Rect2:
	var from := rooms[room.parent]
	var dir := direction(from, room)
	var a := from.center + dir * from.template.size / 2.0
	var b := room.center - dir * room.template.size / 2.0
	var side := dir.orthogonal().abs() * DOOR_WIDTH / 2.0
	return Rect2(a, Vector2.ZERO).expand(b).grow_individual(side.x, side.y, side.x, side.y)


## Kompakte Beschreibung, um zwei Level zu vergleichen.
func fingerprint() -> String:
	var parts := PackedStringArray()
	for room in rooms:
		parts.append(str([room.id, room.parent, room.kind, room.lock, room.key,
			room.cell, room.template_name, room.flip, room.center, room.waves,
			room.health_tier, room.damage_tier]))
	return "\n".join(parts)
