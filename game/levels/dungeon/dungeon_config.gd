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
@export_range(0, 1) var ranged_chance := 0.4
@export var templates: Array[RoomTemplate] = []
