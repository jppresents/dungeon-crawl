class_name RoomTemplate
extends Resource
## Handgebauter Raum als Daten. Alle Punkte sind relativ zur Raummitte.
## Türen sitzen immer mittig in den Wänden. Vor ihnen und in der Raummitte muss Platz
## bleiben und alles muss erreichbar sein, das prüft test_templates.
## Rechtecke sind Standflächen. Wände ragen im Bild darüber hinaus nach oben.

enum Kind { START, TRAVEL, COMBAT, ITEM, MINIBOSS, BOSS }

@export var kinds: Array[Kind] = []
@export var size := Vector2(480, 288)
@export var pillars := PackedVector2Array()
@export var pillar_radius := 15.0
## Halten alles auf: Figuren, Schüsse, Blicke und Licht. Was sich berührt, wächst zusammen.
@export var walls: Array[Rect2] = []
## Brüstungen. Halten nur Figuren auf, Schüsse und Schläge gehen darüber.
@export var low_walls: Array[Rect2] = []
## Schächte im Boden. Halten nur Figuren auf.
@export var shafts: Array[Rect2] = []
## Leuchten und halten auf wie Säulen.
@export var crystals := PackedVector2Array()
## Hier erscheinen Gegner.
@export var spawns := PackedVector2Array()

const CRYSTAL_RADIUS := 9.0


## Der Raum an den Achsen gespiegelt, an denen [param flip] -1 ist. Aus einer Vorlage
## werden so bis zu vier Räume.
func mirrored(flip: Vector2) -> RoomTemplate:
	if flip == Vector2.ONE:
		return self
	var result: RoomTemplate = duplicate()
	var turn := Transform2D().scaled(flip)
	result.pillars = turn * pillars
	result.crystals = turn * crystals
	result.spawns = turn * spawns
	result.walls = _turned(walls, turn)
	result.low_walls = _turned(low_walls, turn)
	result.shafts = _turned(shafts, turn)
	return result


## Alle Hindernisse für die Wegfindung, um [param center] herum.
func build_nav(center: Vector2) -> RoomNav:
	var nav := RoomNav.new(Rect2(center - size / 2.0, size))
	for box: Rect2 in walls + low_walls + shafts:
		nav.add_box(Rect2(center + box.position, box.size))
	for pillar in pillars:
		nav.add_circle(center + pillar, pillar_radius)
	for crystal in crystals:
		nav.add_circle(center + crystal, CRYSTAL_RADIUS)
	return nav


static func _turned(boxes: Array[Rect2], turn: Transform2D) -> Array[Rect2]:
	var result: Array[Rect2] = []
	for box in boxes:
		result.append(turn * box)
	return result
