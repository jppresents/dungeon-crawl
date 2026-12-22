class_name RoomTemplate
extends Resource
## Handgebauter Raum als Daten. Alle Punkte sind relativ zur Raummitte.
## Türen sitzen immer mittig in den Wänden, der Weg dorthin muss frei bleiben.

enum Kind { START, TRAVEL, COMBAT, ITEM, MINIBOSS, BOSS }

@export var kinds: Array[Kind] = []
@export var size := Vector2(480, 288)
## Säulen sind rund, damit Gegner ohne Wegfindung daran vorbeigleiten.
@export var pillars := PackedVector2Array()
@export var pillar_radius := 15.0
## Hier erscheinen Gegner.
@export var spawns := PackedVector2Array()
