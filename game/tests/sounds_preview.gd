extends SceneTree
## Aufruf: ./start.sh sounds
## Vergleicht die Vorschläge aus tools/make_sounds.py im Testraum. F1 bis F5 wählt die
## Technik, 1 bis 4 die Variation, Q und E die Waffe, G echte Gegner statt Zielpuppen.

const DUMMY := preload("res://actors/melee/melee_enemy.tscn")
const DUMMY_SPOTS: Array[Vector2] = [Vector2(288, 150), Vector2(288, 202), Vector2(350, 176)]
const DUMMY_HEALTH := 8
const RESPAWN := 1.2
const RETURN_SPEED := 90.0

var _demo := SoundDemo.new()
var _weapon := 0
var _fighting := false
## Jede Zielpuppe mit ihrem Platz.
var _dummies: Dictionary[Enemy, Vector2] = {}


func _initialize() -> void:
	if not _demo.load_index():
		printerr("Keine Sounds gefunden. Erst python3 tools/make_sounds.py aufrufen.")
		quit(1)
		return
	CombatRoom.is_choosing = false
	_demo.weapon_step.connect(_step_weapon)
	_demo.fight_toggled.connect(_toggle_fight)
	root.add_child.call_deferred(_demo)
	scene_changed.connect(_set_up)
	change_scene_to_file.call_deferred("res://levels/combat_room.tscn")


func _set_up() -> void:
	var room := current_scene as CombatRoom
	if room == null:
		return
	room.player.weapon = Dungeon.WEAPONS[_weapon]
	_demo.follow(room.player)
	_demo.fighting = _fighting
	_dummies.clear()
	if _fighting:
		return
	for enemy in room.player.living_targets():
		enemy.free()
	for spot in DUMMY_SPOTS:
		_add_dummy(room, spot)


## Nach dem Rückstoß gehen die Puppen zurück, sonst wären sie bald außer Reichweite.
func _physics_process(delta: float) -> bool:
	for dummy: Enemy in _dummies:
		if not dummy.is_dead() and dummy.knockback == Vector2.ZERO:
			dummy.position = dummy.position.move_toward(_dummies[dummy], RETURN_SPEED * delta)
	return false


## Steht nur da und lässt sich zerlegen. Danach kommt an derselben Stelle eine neue.
func _add_dummy(room: CombatRoom, spot: Vector2) -> void:
	var dummy: Enemy = DUMMY.instantiate()
	dummy.position = spot
	dummy.speed = 0.0
	dummy.max_health = DUMMY_HEALTH
	dummy.attack_cooldown = INF
	dummy.set("attack_distance", -1.0)
	_dummies[dummy] = spot
	dummy.died.connect(func() -> void:
		_dummies.erase(dummy)
		create_timer(RESPAWN).timeout.connect(func() -> void:
			if is_instance_valid(room):
				_add_dummy(room, spot)))
	room.player.get_parent().add_child(dummy)


func _step_weapon(step: int) -> void:
	var room := current_scene as CombatRoom
	if room == null or not room.player.can_swap_weapon():
		return
	_weapon = posmod(_weapon + step, Dungeon.WEAPONS.size())
	room.player.weapon = Dungeon.WEAPONS[_weapon]


func _toggle_fight() -> void:
	_fighting = not _fighting
	CombatRoom.encounter = CombatRoom.Encounter.WAVES
	reload_current_scene()
