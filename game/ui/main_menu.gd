extends Control
## Auswahl beim Start: Dungeon oder Test Modus. Der Dungeon beginnt in der Hub-Welt.


func _ready() -> void:
	%Dungeon.pressed.connect(_enter_dungeon)
	%CombatRoom.pressed.connect(_open.bind("res://levels/combat_room.tscn"))
	%Dungeon.grab_focus()


func _enter_dungeon() -> void:
	if OS.has_feature("web"):
		var address := str(JavaScriptBridge.eval("location.search", true))
		if start_from_address(address):
			_open(Hub.DUNGEON)
			return
	_open(Dungeon.HUB)


## Mit ?seed=123 geht es am Hub vorbei in diesen Level, mit &tier=7 in Tier 7. Gesperrte
## Tiers öffnet das nicht, sonst ließen sie sich so überspringen.
static func start_from_address(query: String) -> bool:
	var values := {}
	for pair in query.trim_prefix("?").split("&"):
		values[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	var level_seed: String = values.get("seed", "")
	if not level_seed.is_valid_int():
		return false
	var tier: String = values.get("tier", "")
	var wanted := tier.to_int() if tier.is_valid_int() else 1
	Dungeon.start_new(level_seed.to_int(),
		clampi(wanted, 1, SaveGame.progress.highest_open_tier()))
	return true


func _open(scene: String) -> void:
	LoadingScreen.open(get_tree(), scene)
