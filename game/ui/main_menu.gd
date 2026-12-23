extends Control
## Auswahl beim Start: Dungeon oder Test Modus. Vor dem Dungeon wählt man sein Tier.

const CONFIG := preload("res://levels/dungeon/dungeon_config.tres")
const TIER_BUTTON_SIZE := Vector2(56, 48)


func _ready() -> void:
	%Dungeon.pressed.connect(_show_tiers.bind(true))
	%CombatRoom.pressed.connect(_open.bind("res://levels/combat_room.tscn"))
	%Back.pressed.connect(_show_tiers.bind(false))
	for tier in range(1, CONFIG.tiers.size() + 1):
		var button := Button.new()
		button.text = str(tier)
		button.custom_minimum_size = TIER_BUTTON_SIZE
		button.pressed.connect(_enter_dungeon.bind(tier))
		%Grid.add_child(button)
	%Dungeon.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if %Tiers.visible and event.is_action_pressed("ui_cancel"):
		_show_tiers(false)


func _show_tiers(wanted: bool) -> void:
	%Tiers.visible = wanted
	%Buttons.visible = not wanted
	(%Grid.get_child(0) if wanted else %Dungeon).grab_focus()


func _enter_dungeon(tier: int) -> void:
	DungeonTier.chosen = tier
	_open("res://levels/dungeon/dungeon.tscn")


func _open(scene: String) -> void:
	LoadingScreen.open(get_tree(), scene)
