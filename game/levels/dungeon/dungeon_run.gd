class_name DungeonRun
extends RefCounted
## Was einen Tod im selben Dungeon übersteht. Alles andere setzen die Räume zurück.

var layout: DungeonLayout
var keys: Array[int] = []
var opened_locks: Array[int] = []
var visited: Array[int] = []
var miniboss_beaten := false


func _init(new_layout: DungeonLayout) -> void:
	layout = new_layout


## Schlüssel, deren Schloss noch zu ist.
func unused_keys() -> Array[int]:
	return keys.filter(func(key: int) -> bool: return key not in opened_locks)
