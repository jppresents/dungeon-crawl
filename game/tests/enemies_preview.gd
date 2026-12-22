extends SceneTree
## Aufruf: ./start.sh enemies [Name]
## Startet den Test Modus mit seinem Menü oder gleich gegen einen Gegner.
## Es gelten die Namen aus der Liste, etwa Rammbock, oder aus EnemyRoster, etwa charger.


func _initialize() -> void:
	_start.call_deferred()


func _start() -> void:
	var args := OS.get_cmdline_user_args()
	var wanted := args[0].to_lower() if args else ""
	var found := false
	for enemy in EnemyRoster.TITLES:
		if wanted in [String(enemy), EnemyRoster.TITLES[enemy].to_lower()]:
			CombatRoom.encounter = CombatRoom.Encounter.SINGLE
			CombatRoom.single = enemy
			CombatRoom.is_choosing = false
			found = true
	if wanted and not found:
		printerr("Unbekannter Gegner. Möglich sind: ", ", ".join(EnemyRoster.TITLES.values()))
		quit(1)
		return
	change_scene_to_file("res://levels/combat_room.tscn")
