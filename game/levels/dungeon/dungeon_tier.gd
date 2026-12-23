class_name DungeonTier
extends Resource
## Eine Schwierigkeitsstufe des Dungeons. Alle stehen der Reihe nach in
## [member DungeonConfig.tiers], Tier 1 zuerst.

## Tier des nächsten neuen Dungeons, zählt ab 1. Das Hauptmenü stellt es ein.
static var chosen := 1

@export_group("Aufbau")
## Mit Start und Boss.
@export_range(3, 40) var rooms := 8
## So viele davon liegen neben dem Hauptweg. Ohne ist der Dungeon linear.
@export_range(0, 20) var branches := 2
## Verschlossene Türen. Jede braucht eine Abzweigung für ihren Schlüssel, was an
## Abzweigungen übrig ist, wird Schatzraum.
@export_range(0, 20) var locks := 1
## Sonst sind alle Räume auf dem Hauptweg Kampfräume.
@export var has_travel_rooms := true
@export var has_miniboss := true

@export_group("Gegner")
## Kommen in diesem Tier dazu und in allen späteren wieder vor.
@export var new_enemies: Array[StringName] = []
## Ohne Zwischenboss gelten überall die Werte davor.
@export_range(1, 5) var waves_before_miniboss := 2
@export_range(1, 5) var waves_after_miniboss := 3
## Wellen werden eine nach der anderen größer, höchstens so groß.
@export_range(1, 4) var max_wave_size := 3
## Lebens- und Schadensstufen zusammen. Wie sie sich aufteilen, wird je Dungeon
## ausgewürfelt. Der Zwischenboss zählt zu den Räumen davor, der Endboss zu denen danach.
@export_range(0, 6) var upgrades_before_miniboss := 0
@export_range(0, 6) var upgrades_after_miniboss := 0
## Mit 2 wartet am Ende nur ein Zwischenboss.
@export_range(2, 4) var boss_skills := 3
