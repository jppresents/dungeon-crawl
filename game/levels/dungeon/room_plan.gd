class_name RoomPlan
extends RefCounted
## Ein Raum im Bauplan. Erst Knoten im Baum, danach mit Platz und Inhalt.

const NONE := -1

var id := 0
## Raum, durch den man hierher kommt. Der Start hat keinen.
var parent := NONE
var kind := RoomTemplate.Kind.TRAVEL
## Schloss an der Tür vom Elternraum hierher.
var lock := NONE
## Schlüssel, der hier liegt. Schlüssel n öffnet nur Schloss n.
var key := NONE
## Liegt hinter dem Miniboss und ist deshalb schwerer.
var is_late := false

var cell := Vector2i.ZERO
## Schon gespiegelt, siehe [method RoomTemplate.mirrored].
var template: RoomTemplate
var template_name := ""
var flip := Vector2.ONE
var center := Vector2.ZERO
## Kampfräume: Wellen nacheinander. Sonst höchstens eine Gruppe, die schon wartet.
var waves: Array[Array] = []

## Stufen aller Gegner in diesem Raum, siehe [Enemy].
var health_tier := 0
var damage_tier := 0


## Schließen sich die Türen, bis alle Wellen besiegt sind?
func locks_in() -> bool:
	return kind in [RoomTemplate.Kind.COMBAT, RoomTemplate.Kind.MINIBOSS, RoomTemplate.Kind.BOSS]


func rect() -> Rect2:
	return Rect2(center - template.size / 2.0, template.size)
