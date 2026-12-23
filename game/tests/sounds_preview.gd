extends SceneTree
## Aufruf: ./start.sh sounds
## Vergleicht die Vorschläge für Gegnerangriffe aus tools/make_sounds.py im Test Modus.
## F1 bis F4 wählt die Energie, 1 bis 4 die Gewichtung, Q und E den Gegner.
## Der Spieler verliert dabei kein Leben.

## Greift nicht an.
const SILENT: Array[StringName] = [&"warden"]

var _demo := EnemySoundDemo.new()
var _names: Array[StringName] = []
var _chosen := 0


func _initialize() -> void:
	if not _demo.load_index():
		printerr("Keine Sounds gefunden. Erst python3 tools/make_sounds.py gegner aufrufen.")
		quit(1)
		return
	for name in EnemyRoster.TITLES:
		if name not in SILENT:
			_names.append(name)
	for boss in BossRoster.bodies():
		_names.append(BossRoster.mini(boss))
	_demo.enemy_step.connect(_step)
	root.add_child.call_deferred(_demo)
	scene_changed.connect(_set_up)
	_choose()
	change_scene_to_file.call_deferred("res://levels/combat_room.tscn")


func _choose() -> void:
	var name := _names[_chosen]
	CombatRoom.is_choosing = false
	if BossRoster.has(name):
		CombatRoom.encounter = CombatRoom.Encounter.MINIBOSS
		CombatRoom.boss = name
	else:
		CombatRoom.encounter = CombatRoom.Encounter.SINGLE
		CombatRoom.single = name
	_demo.title = EnemyRoster.title(name)


func _step(step: int) -> void:
	_chosen = posmod(_chosen + step, _names.size())
	_choose()
	reload_current_scene()


func _set_up() -> void:
	var room := current_scene as CombatRoom
	if room:
		room.player.hurt.connect(func() -> void: room.player.health = room.player.max_health)
