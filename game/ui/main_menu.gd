extends Control
## Auswahl beim Start: Dungeon oder Testraum für das Kampfgefühl.


func _ready() -> void:
	%Dungeon.pressed.connect(_open.bind("res://levels/dungeon/dungeon.tscn"))
	%CombatRoom.pressed.connect(_open.bind("res://levels/combat_room.tscn"))
	%Dungeon.grab_focus()


func _open(scene: String) -> void:
	get_tree().change_scene_to_file(scene)
