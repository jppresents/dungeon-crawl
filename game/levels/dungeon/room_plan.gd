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
var template: RoomTemplate
var center := Vector2.ZERO
## Kampfräume: Wellen nacheinander. Sonst höchstens eine Gruppe, die schon wartet.
var waves: Array[Array] = []


## Schließen sich die Türen, bis alle Wellen besiegt sind?
func locks_in() -> bool:
	return kind in [RoomTemplate.Kind.COMBAT, RoomTemplate.Kind.MINIBOSS, RoomTemplate.Kind.BOSS]


## Kann hier eine Figur mit Abstand [param margin] zu Wänden und Säulen stehen?
func has_space_at(point: Vector2, margin: float) -> bool:
	if not rect().grow(-margin).has_point(point):
		return false
	for pillar in template.pillars:
		if point.distance_to(center + pillar) < template.pillar_radius + margin:
			return false
	return true


func rect() -> Rect2:
	return Rect2(center - template.size / 2.0, template.size)
