extends HBoxContainer
## Wählt im Testraum, gegen wen gekämpft wird. Antippen startet den Kampf neu.
## "Gegner" klappt eine Liste mit allen einzelnen Gegnern auf.

signal chosen(encounter: CombatRoom.Encounter)

const LABELS: Dictionary[CombatRoom.Encounter, String] = {
	CombatRoom.Encounter.WAVES: "Wellen",
	CombatRoom.Encounter.MINIBOSS: "Miniboss",
	CombatRoom.Encounter.BOSS: "Boss",
}
const BUTTON_SIZE := Vector2(58, 28)
const LIST_BUTTON_SIZE := Vector2(80, 28)
const LIST_COLUMNS := 4
const LIST_GAP := 5
const IDLE_ALPHA := 0.55

var _list := GridContainer.new()


func _ready() -> void:
	theme = preload("res://ui/theme.tres")
	for encounter in LABELS:
		var is_current := encounter == CombatRoom.encounter
		add_child(_button(LABELS[encounter], BUTTON_SIZE, is_current, IDLE_ALPHA,
			func() -> void: chosen.emit(encounter)))
	add_child(_button("Gegner", BUTTON_SIZE, CombatRoom.encounter == CombatRoom.Encounter.SINGLE,
		IDLE_ALPHA, func() -> void: _list.visible = not _list.visible))
	_build_list()


func open_list() -> void:
	_list.visible = true


func _build_list() -> void:
	_list.theme = theme
	_list.visible = false
	_list.columns = LIST_COLUMNS
	_list.add_theme_constant_override("h_separation", LIST_GAP)
	_list.add_theme_constant_override("v_separation", LIST_GAP)
	for enemy in EnemyRoster.TITLES:
		var is_current := CombatRoom.encounter == CombatRoom.Encounter.SINGLE \
			and CombatRoom.single == enemy
		_list.add_child(_button(EnemyRoster.TITLES[enemy], LIST_BUTTON_SIZE, is_current, 1.0,
			func() -> void:
				CombatRoom.single = enemy
				chosen.emit(CombatRoom.Encounter.SINGLE)))
	_list.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_list.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_list.offset_left = offset_right
	_list.offset_right = offset_right
	_list.offset_top = offset_top + BUTTON_SIZE.y + LIST_GAP
	add_sibling.call_deferred(_list)


func _button(label: String, wanted_size: Vector2, is_current: bool, idle_alpha: float,
		action: Callable) -> Button:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = wanted_size
	button.add_theme_font_override("font", Fonts.SMALL)
	# Sonst löst die Leertaste nach dem Antippen den Knopf statt den Angriff aus.
	button.focus_mode = Control.FOCUS_NONE
	if is_current:
		button.add_theme_color_override("font_color", Glow.GOLD)
	else:
		button.modulate.a = idle_alpha
	button.pressed.connect(action)
	return button
