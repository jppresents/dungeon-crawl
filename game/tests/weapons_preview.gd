extends SceneTree
## Aufruf: ./start.sh weapons
## Startet den Testraum mit Gegnern, in dem zusätzlich alle Waffen liegen.
## Nach dem Tod oder einem Wechsel zum Boss behält man die getragene.

const FIRST_SPOT := Vector2(148, 282)
const SPACING := Vector2(48, 0)

var _weapon: WeaponData


func _initialize() -> void:
	CombatRoom.is_choosing = false
	scene_changed.connect(_lay_out)
	change_scene_to_file.call_deferred("res://levels/combat_room.tscn")


func _lay_out() -> void:
	var room := current_scene as CombatRoom
	if room == null:
		return
	var player := room.player
	if _weapon:
		player.weapon = _weapon
	player.weapon_changed.connect(func() -> void: _weapon = player.weapon)
	var weapons := WeaponRoster.WEAPONS.values()
	for i in weapons.size():
		if weapons[i] == player.weapon:
			continue
		var pickup := WeaponPickup.new()
		pickup.weapon = weapons[i]
		pickup.player = player
		pickup.position = FIRST_SPOT + SPACING * i
		# Unter allen Figuren, wie die Räume im Dungeon.
		pickup.z_index = Glow.GROUND_Z
		room.get_node("Screen/World").add_child(pickup)
