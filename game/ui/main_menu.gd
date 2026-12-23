extends Control
## Auswahl beim Start: Dungeon oder Test Modus.


func _ready() -> void:
	%Dungeon.pressed.connect(_open.bind("res://levels/dungeon/dungeon.tscn"))
	%CombatRoom.pressed.connect(_open.bind("res://levels/combat_room.tscn"))
	%Dungeon.grab_focus()


func _open(scene: String) -> void:
	LoadingScreen.open(get_tree(), scene)
