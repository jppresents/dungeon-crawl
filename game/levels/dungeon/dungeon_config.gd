class_name DungeonConfig
extends Resource
## Stellschrauben der Generierung. Eine andere Dungeon-Länge ist nur eine andere Zahl.

@export_range(6, 40) var min_rooms := 6
@export_range(6, 40) var max_rooms := 8
## Anteil der Räume, die neben dem Hauptweg liegen.
@export_range(0, 0.5) var branch_share := 0.3
## Je angefangene so viele Räume gibt es ein Schloss, mindestens eines.
@export var rooms_per_lock := 7
@export var waves_before_miniboss := 2
@export var waves_after_miniboss := 3
@export var max_wave_size := 3
## So oft liegt jeder Gegner im Beutel, aus dem alle Gruppen gezogen werden. Erst wenn
## er leer ist, wiederholt sich etwas. So kommt in jedem Level viel Verschiedenes vor.
@export var enemy_counts: Dictionary[StringName, int] = {
	&"melee": 3, &"ranged": 2, &"charger": 1, &"jumper": 1, &"burrower": 1, &"orbiter": 1,
	&"mortar": 1, &"beamer": 1, &"stomper": 1, &"shield_bearer": 1, &"sleeper": 1,
	&"splitter": 1, &"swarm": 1, &"warden": 1, &"summoner": 1, &"bomber": 1,
}
@export var templates: Array[RoomTemplate] = []
